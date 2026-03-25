DbdocEngine::Engine.routes.draw do
  # ------------------------
  # Authentication Routes
  # ------------------------
  get    "login",  to: "db_doc_sessions#new"       # Login form
  post   "login",  to: "db_doc_sessions#create"    # Perform login
  delete "logout", to: "db_doc_sessions#destroy"   # Perform logout

  # ------------------------
  # Admin Namespace
  # ------------------------
  namespace :admin do
    get "dashboard", to: "dashboard#index"
    root to: "db_design_dynamic_tables#index" # Admin dashboard
    get  "export_data", to: "data_transfer#export_data", defaults: { format: :json }
    post "import_data", to: "data_transfer#import_data"
    post "import_schema", to: "data_transfer#import_schema"

    # Routes for dynamic tables
    resources :db_design_dynamic_tables, except: [ :show ] do
      collection do
        get :render_column_fields              # Render dynamic column fields
        get :columns                           # List columns for all tables
        get :check_column_dependency           # Check column dependencies
        get :deleted_tables                    # View soft-deleted tables
        get :export_all_to_excel, defaults: { format: "xlsx" } # Export all tables to Excel
      end

      member do
        get    :columns                        # List columns for a specific table
        get    :show_table_info                # Show table metadata
        patch  :restore                        # Restore a soft-deleted table
        delete :permanent_destroy              # Permanently delete a table
        get    :export_to_excel                # Export a specific table to Excel
      end
    end

    # Routes for table groups
    resources :db_design_table_groups, except: [ :show ] do
      collection do
        get :deleted_groups                    # View soft-deleted groups
        get :existing_names                    # Check for existing group names
      end

      member do
        patch  :restore                        # Restore a soft-deleted group
        delete :permanent_destroy              # Permanently delete a group
      end
    end
  end

  # ------------------------
  # Public Routes
  # ------------------------
  root "home#index" # Application landing page

  get "group_details/:id", to: "home#group_details", as: "group_details"      # Show group details
  get "table_details/:id", to: "home#table_details", as: "table_details"      # Show table details

  get "changelogs",        to: "home#changelogs",        as: "changelogs"     # List all changelogs
  get "changelogs/:id",    to: "home#changelog_details", as: "changelog_details" # Show specific changelog

  get "schema_diagram", to: "schema_diagram#index", as: "schema_diagram"
  get "schema_diagram/data", to: "schema_diagram#data", defaults: { format: :json }
  # Make sure the route is accessible via AJAX/fetch
  match "schema_diagram/data", to: "schema_diagram#data", via: [ :get, :post ], as: "schema_diagram_data_ajax"


  # ------------------------
  # Health Check Route
  # ------------------------
  get "up", to: "rails/health#show", as: :rails_health_check # Health check endpoint
end
