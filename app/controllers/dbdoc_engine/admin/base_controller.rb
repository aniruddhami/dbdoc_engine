# This is the base controller for all admin-related controllers.
# It ensures authentication and defines shared helper methods for permission checks.
module DbdocEngine
  class Admin::BaseController < ApplicationController
    # Ensure that only authenticated users can access admin controllers
    before_action :require_authentication

    # Checks if the current user has permission to edit resources.
    # Typically allows access for users with the 'admin' role or higher.
    def can_edit?
      current_user.admin_or_higher?
    end

    # Checks if the current user has permission to delete resources.
    # Only users with the 'superadmin' role are allowed.
    def can_delete?
      current_user.superadmin?
    end

    # Expose permission check methods to views
    helper_method :can_edit?, :can_delete?
  end
end
