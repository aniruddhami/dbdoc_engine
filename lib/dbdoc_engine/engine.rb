require "rails/engine"
require "kaminari"
require "kaminari-bootstrap"
require "turbo-rails"
require "stimulus-rails"
require "inline_svg"
require "caxlsx"
require "caxlsx_rails"
require "zip"
require "select2-rails"

module DbdocEngine
  class Engine < ::Rails::Engine
    isolate_namespace DbdocEngine

    config.autoload_paths += %W[
      #{root}/app/models/concerns
      #{root}/app/controllers/concerns
      #{root}/app/models/DbdocEngine/concerns
      #{root}/app/controllers/DbdocEngine/concerns
    ]

    config.app_middleware.use(
      Rack::Static,
      urls: [ "/dbdoc_engine_assets" ],  # URL prefix
      root: DbdocEngine::Engine.root.join("public")  # Engine's public dir
    )

    # Single consolidated initializer
    initializer "dbdoc_engine.config" do |app|
      # Asset paths
      app.config.assets.paths << root.join("app/assets/stylesheets")
      app.config.assets.paths << root.join("app/assets/images")
      app.config.assets.paths << root.join("app/javascript") # Added JavaScript directory
      app.config.assets.paths << root.join("node_modules/bootstrap/dist/js")
      app.config.assets.paths << root.join("node_modules/@popperjs/core/dist/umd")

      # Precompile list
      app.config.assets.precompile += %w[
        dbdoc_engine/application.css
        dbdoc_engine/application.js
        dbdoc_engine/*.svg
        dbdoc_engine/*.png
      ]

      # Importmap configuration
      Rails.application.importmap.draw do
        eval File.read(DbdocEngine::Engine.root.join("config/importmap.rb"))
      end

      app.config.importmap.cache_sweepers += [ root.join("app/javascript").to_s ]
    end
    rake_tasks do
      load 'tasks/dbdoc_engine_tasks.rake'
    end
  end
end
