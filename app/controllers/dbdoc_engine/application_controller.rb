# The ApplicationController serves as the base controller for all other controllers in the application.
# It includes shared behavior such as internationalization, authentication helpers,
# browser compatibility enforcement, and global data loading.
module DbdocEngine
  class ApplicationController < ActionController::Base
    # Makes the following methods available to views:
    # - current_user: returns the currently logged-in user
    # - user_signed_in?: checks if a user is signed in
    # - require_authentication: ensures a user is authenticated
    helper_method :current_user, :user_signed_in?, :require_authentication

    # Includes language-switching functionality
    include DbdocEngine::Concerns::Internationalization

    # Only allows modern browsers that support key modern web features such as:
    # - WebP images, Web Push, App Badges, Import Maps
    # - CSS nesting and the :has() pseudo-class
    # allow_browser versions: :modern

    # Loads table groups and their dynamic tables before every controller action
    before_action :load_groups

    private

    # Returns the currently logged-in user, or nil if not logged in.
    def current_user
      @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
    end

    # Returns true if a user is signed in, false otherwise.
    def user_signed_in?
      current_user.present?
    end

    # Ensures the user is authenticated.
    # Redirects to the login page with an alert if not signed in.
    def require_authentication
      return if user_signed_in?

      redirect_to login_path, alert: "You must log in to access this page"
    end

    # Ensures the user is an admin or higher.
    # Redirects to the login page with an alert if not authorized.
    def require_admin
      return if user_signed_in? && current_user.admin_or_higher?

      redirect_to login_path, alert: "You must be an admin to access this page"
    end

    # Ensures the user is a superadmin.
    # Redirects to the login page with an alert if not authorized.
    def require_superadmin
      return if user_signed_in? && current_user.superadmin?

      redirect_to login_path, alert: "You must be a superadmin to access this page"
    end

    # Loads all table groups and their associated dynamic tables.
    # This is made available globally through @groups, often used in layouts or sidebars.
    def load_groups
      @groups = DbDesignTableGroup.includes(:db_design_dynamic_tables).all
    end
  end
end
