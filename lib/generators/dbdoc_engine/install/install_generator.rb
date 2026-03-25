require "rails/generators"
require "rails/generators/base"
require "rake"

module DbdocEngine
  module Generators
    class InstallGenerator < Rails::Generators::Base
      desc "Install DbdocEngine: copies migrations, seeds default users, configures routes and JS"

      source_root File.expand_path("templates", __dir__)

      def welcome
        say ""
        say "=" * 60, :green
        say "  DbdocEngine Installer", :green
        say "=" * 60, :green
        say ""
        say "  This will set up DbdocEngine in your Rails application.", :cyan
        say "  Rails version detected: #{Rails.version}", :cyan
        say ""
      end

      def check_prerequisites
        say_step "Checking prerequisites..."

        unless defined?(ActiveRecord::Base)
          say "ERROR: ActiveRecord is required. Please ensure your app uses ActiveRecord.", :red
          raise SystemExit
        end

        db_config = ActiveRecord::Base.connection_db_config
        say_done "Database: #{db_config.adapter} (#{db_config.database})"
      end

      def copy_and_run_migrations
        rails_version = Rails.version.to_f

        say_step "Copying migrations (Rails #{rails_version >= 8.0 ? '8.x' : '7.x'})..."
        copy_migrations(rails_version)
        say_done "Migrations copied"

        Rake::Task.clear
        Rails.application.load_tasks

        invoke_task("dbdoc_engine:install:migrations", "Installing engine migrations")
        invoke_task("db:migrate", "Running migrations")
      end

      def seed_default_users
        say_step "Seeding default users..."

        Rake::Task.clear
        Rails.application.load_tasks

        invoke_task("dbdoc_engine:install:seeds", "Copying seed file")
        invoke_task("dbdoc_engine:db:seed", "Creating default users")

        say_done "Default users created (user / admin / superadmin)"
      end

      def setup_javascript
        rails_version = Rails.version.to_f

        if rails_version < 8.0
          install_js_stack
        end

        update_importmap
        update_application_js

        if rails_version < 8.0
          update_manifest
        end
      end

      def setup_routes
        update_routes
      end

      def complete
        say ""
        say "=" * 60, :green
        say "  DbdocEngine installed successfully!", :green
        say "=" * 60, :green
        say ""
        say "  Access your documentation at: http://localhost:3000/dbdoc", :cyan
        say ""
        say "  Default login credentials:", :cyan
        say "    user      / password123  (read-only)", :cyan
        say "    admin     / password123  (can edit)", :cyan
        say "    superadmin/ password123  (full control)", :cyan
        say ""
        say "  To uninstall later:", :yellow
        say "    bin/rails generate dbdoc_engine:uninstall", :yellow
        say ""
      end

      private

      def copy_migrations(rails_version)
        source_dir = rails_version >= 8.0 ? "rails8" : "rails7"
        Dir[File.join(self.class.source_root, "db/migrate/#{source_dir}/*.rb")].each do |file|
          dest = "db/migrate/#{File.basename(file)}"
          if File.exist?(File.join(destination_root, dest))
            say_status("exists", dest, :blue)
          else
            copy_file file, dest
          end
        end
      end

      def install_js_stack
        importmap_path = File.join(destination_root, "config/importmap.rb")
        js_path = File.join(destination_root, "app/javascript/application.js")
        unless File.exist?(importmap_path) && File.exist?(js_path)
          say_step "Installing Importmap, Turbo, and Stimulus..."
          system("rails importmap:install")
          system("rails turbo:install stimulus:install")
          say_done "JS stack installed"
        end
      end

      def invoke_task(task, message)
        say_step "#{message}..."
        Rake::Task[task].reenable
        Rake::Task[task].invoke
        say_done message
      rescue RuntimeError => e
        say "  Warning: #{e.message}", :yellow
      end

      def update_routes
        routes_path = File.join(destination_root, "config/routes.rb")
        mount_line = "  mount DbdocEngine::Engine => \"/dbdoc\"\n"

        content = File.read(routes_path)
        if content.include?("mount DbdocEngine::Engine")
          say_done "Route already configured"
          return
        end

        say_step "Adding engine route to routes.rb..."
        new_content = content.sub(
          /Rails\.application\.routes\.draw do\n/,
          "Rails.application.routes.draw do\n#{mount_line}"
        )
        File.write(routes_path, new_content)
        say_done "Route added: mount DbdocEngine::Engine => \"/dbdoc\""
      rescue StandardError => e
        say "  Warning: Could not update routes.rb: #{e.message}", :yellow
        say "  Please add manually: mount DbdocEngine::Engine => \"/dbdoc\"", :yellow
      end

      def update_importmap
        importmap_path = File.join(destination_root, "config/importmap.rb")
        pin_code = <<~RUBY

          if defined?(DbdocEngine)
            pin_all_from DbdocEngine::Engine.root.join("app/javascript/dbdoc_engine"),
              under: "dbdoc_engine",
              to: "dbdoc_engine"
          end
        RUBY

        content = File.exist?(importmap_path) ? File.read(importmap_path) : ""
        if content.include?("pin_all_from DbdocEngine::Engine.root.join")
          say_done "Importmap pins already configured"
          return
        end

        say_step "Adding pins to importmap.rb..."
        File.open(importmap_path, "a") { |f| f.puts pin_code }
        say_done "Importmap pins added"
      rescue StandardError => e
        say "  Warning: Could not update importmap.rb: #{e.message}", :yellow
      end

      def update_application_js
        js_path = File.join(destination_root, "app/javascript/application.js")
        import_line = 'import "dbdoc_engine/application";'

        content = File.exist?(js_path) ? File.read(js_path) : ""
        if content.include?(import_line)
          say_done "application.js already configured"
          return
        end

        say_step "Adding import to application.js..."
        File.write(js_path, "#{import_line}\n#{content}")
        say_done "JS import added"
      rescue StandardError => e
        say "  Warning: Could not update application.js: #{e.message}", :yellow
      end

      def update_manifest
        manifest_path = File.join(destination_root, "app/assets/config/manifest.js")
        manifest_code = <<~JS.chomp
          //= link_tree ../images
          //= link_directory ../stylesheets .css
          //= link dbdoc_engine/log_in_image.png
          //= link dbdoc_engine/dbdoc_application.css
          //= link dbdoc_engine/header.css
          //= link dbdoc_engine/sidebar.css
          //= link dbdoc_engine/ecommerce.css
          //= link dbdoc_engine/group_details.css
          //= link dbdoc_engine/table_details.css
          //= link dbdoc_engine/changelog.css
          //= link dbdoc_engine/loading_spinner.css
          //= link dbdoc_engine/dashboard.css
          //= link dbdoc_engine/schema_diagram.css
          //= link dbdoc_engine/admin_header.css
          //= link dbdoc_engine/login.css
          //= link dbdoc_engine/admin.css
          //= link_tree ../../javascript
          //= link_tree ../../../vendor/javascript
        JS

        if File.exist?(manifest_path)
          content = File.read(manifest_path)
          if content.include?("dbdoc_engine/log_in_image.png")
            say_done "manifest.js already configured"
            return
          end
          say_step "Adding assets to manifest.js..."
          File.open(manifest_path, "a") { |f| f.puts manifest_code }
        else
          say_step "Creating manifest.js..."
          FileUtils.mkdir_p(File.dirname(manifest_path))
          File.write(manifest_path, manifest_code)
        end
        say_done "manifest.js updated"
      rescue StandardError => e
        say "  Warning: Could not update manifest.js: #{e.message}", :yellow
      end

      def say_step(message)
        say "  ▶ #{message}", :yellow
      end

      def say_done(message)
        say "  ✔ #{message}", :green
      end
    end
  end
end
