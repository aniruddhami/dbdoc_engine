require "rails/generators"
require "rails/generators/base"

module DbdocEngine
  module Generators
    class UninstallGenerator < Rails::Generators::Base
      desc "Uninstall DbdocEngine: removes all engine tables, routes, importmap pins, and JS imports"

      DBDOC_TABLES = %w[
        db_design_dynamic_columns
        db_design_dynamic_tables
        db_design_table_groups
        db_design_changelogs
        dbdoc_engine_users
      ].freeze

      def confirm_uninstall
        say ""
        say "=" * 60, :red
        say "  DbdocEngine Uninstall", :red
        say "=" * 60, :red
        say ""
        say "This will permanently remove the following from your application:", :yellow
        say ""
        say "  DATABASE TABLES:", :yellow
        DBDOC_TABLES.each { |t| say "    - #{t}", :red }
        say ""
        say "  FILES & CONFIG:", :yellow
        say "    - DbdocEngine route from config/routes.rb", :red
        say "    - DbdocEngine pins from config/importmap.rb", :red
        say "    - DbdocEngine import from app/javascript/application.js", :red
        say "    - Seed file db/dbdoc_engine_seeds.rb", :red
        say ""
        say "=" * 60, :red
        say ""

        unless yes?("Are you sure you want to uninstall DbdocEngine? (y/N)", :red)
          say "Uninstall cancelled.", :green
          raise SystemExit
        end

        say ""
        if yes?("Do you want to DROP all DbdocEngine tables? This cannot be undone! (y/N)", :red)
          @drop_tables = true
        else
          say "Tables will be preserved. You can drop them manually later.", :yellow
          @drop_tables = false
        end
      end

      def drop_tables
        return unless @drop_tables

        say ""
        say_status("uninstall", "Dropping DbdocEngine tables...", :yellow)

        DBDOC_TABLES.each do |table_name|
          if table_exists?(table_name)
            ActiveRecord::Base.connection.drop_table(table_name, force: :cascade)
            say_status("dropped", table_name, :red)
          else
            say_status("skipped", "#{table_name} (does not exist)", :cyan)
          end
        end

        remove_migration_entries
        say_status("done", "All DbdocEngine tables dropped", :green)
      end

      def remove_route
        routes_path = File.join(destination_root, "config/routes.rb")
        return unless File.exist?(routes_path)

        content = File.read(routes_path)
        if content.include?("DbdocEngine::Engine")
          say_status("uninstall", "Removing DbdocEngine route...", :yellow)
          new_content = content.gsub(/^\s*mount\s+DbdocEngine::Engine.*\n/, "")
          File.write(routes_path, new_content)
          say_status("removed", "DbdocEngine route from routes.rb", :green)
        else
          say_status("skipped", "No DbdocEngine route found in routes.rb", :cyan)
        end
      end

      def remove_importmap_pins
        importmap_path = File.join(destination_root, "config/importmap.rb")
        return unless File.exist?(importmap_path)

        content = File.read(importmap_path)
        if content.include?("DbdocEngine")
          say_status("uninstall", "Removing DbdocEngine importmap pins...", :yellow)
          new_content = content.gsub(/\n*\s*if defined\?\(DbdocEngine\).*?end\n?/m, "\n")
          File.write(importmap_path, new_content)
          say_status("removed", "DbdocEngine pins from importmap.rb", :green)
        else
          say_status("skipped", "No DbdocEngine pins found in importmap.rb", :cyan)
        end
      end

      def remove_js_import
        js_path = File.join(destination_root, "app/javascript/application.js")
        return unless File.exist?(js_path)

        content = File.read(js_path)
        if content.include?("dbdoc_engine")
          say_status("uninstall", "Removing DbdocEngine JS import...", :yellow)
          new_content = content.gsub(/^.*dbdoc_engine.*\n?/, "")
          File.write(js_path, new_content)
          say_status("removed", "DbdocEngine import from application.js", :green)
        else
          say_status("skipped", "No DbdocEngine import found in application.js", :cyan)
        end
      end

      def remove_seed_file
        seed_file = File.join(destination_root, "db/dbdoc_engine_seeds.rb")
        if File.exist?(seed_file)
          say_status("uninstall", "Removing seed file...", :yellow)
          File.delete(seed_file)
          say_status("removed", "db/dbdoc_engine_seeds.rb", :green)
        end
      end

      def remove_manifest_entries
        manifest_path = File.join(destination_root, "app/assets/config/manifest.js")
        return unless File.exist?(manifest_path)

        content = File.read(manifest_path)
        if content.include?("dbdoc_engine")
          say_status("uninstall", "Removing DbdocEngine manifest entries...", :yellow)
          new_content = content.gsub(/^.*dbdoc_engine.*\n?/, "")
          File.write(manifest_path, new_content)
          say_status("removed", "DbdocEngine entries from manifest.js", :green)
        end
      end

      def final_instructions
        say ""
        say "=" * 60, :green
        say "  DbdocEngine has been uninstalled", :green
        say "=" * 60, :green
        say ""
        say "Next steps:", :yellow
        say "  1. Remove 'gem \"dbdoc_engine\"' from your Gemfile", :yellow
        say "  2. Run 'bundle install'", :yellow
        unless @drop_tables
          say "  3. Manually drop DbdocEngine tables if needed:", :yellow
          DBDOC_TABLES.each { |t| say "     DROP TABLE IF EXISTS #{t} CASCADE;", :cyan }
        end
        say ""
      end

      private

      def table_exists?(table_name)
        ActiveRecord::Base.connection.table_exists?(table_name)
      rescue StandardError
        false
      end

      def remove_migration_entries
        if ActiveRecord::Base.connection.table_exists?(:schema_migrations)
          migration_versions = Dir[File.join(destination_root, "db/migrate/*dbdoc*")].map do |f|
            File.basename(f).split("_").first
          end
          migration_versions.concat(
            Dir[File.join(destination_root, "db/migrate/*db_design*")].map do |f|
              File.basename(f).split("_").first
            end
          )
          migration_versions.concat(
            Dir[File.join(destination_root, "db/migrate/*create_users*")].map do |f|
              File.basename(f).split("_").first
            end
          )

          migration_versions.uniq.each do |version|
            ActiveRecord::Base.connection.execute(
              "DELETE FROM schema_migrations WHERE version = '#{version}'"
            )
          end

          migration_files = Dir[File.join(destination_root, "db/migrate/*db_design*")] +
                            Dir[File.join(destination_root, "db/migrate/*dbdoc*")] +
                            Dir[File.join(destination_root, "db/migrate/*create_users*")]
          migration_files.uniq.each do |f|
            File.delete(f) if File.exist?(f)
            say_status("removed", "Migration: #{File.basename(f)}", :red)
          end
        end
      rescue StandardError => e
        say "Warning: Could not clean migration entries: #{e.message}", :yellow
      end
    end
  end
end
