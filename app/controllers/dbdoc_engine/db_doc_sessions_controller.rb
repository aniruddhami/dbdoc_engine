# Handles user login and logout functionality
module DbdocEngine
  class DbDocSessionsController < ApplicationController
    skip_before_action :verify_authenticity_token
    # Renders the login form
    def new
      # Login form
    end

    # Authenticates the user and starts a session
    def create
      # Find user by username
      user = User.find_by(username: params[:username])

      # Authenticate user with password
      if user&.authenticate(params[:password])
        # Store user ID in session and redirect to admin dashboard
        session[:user_id] = user.id
        redirect_to root_path, notice: 'Logged in successfully!'
      else
        # Redirect back to login with error message
        redirect_to login_path, notice: '❌ Invalid Username or Password'
      end
    end

    # Logs out the user by clearing the session
    def destroy
      # Clear session and redirect to home
      session[:user_id] = nil
      redirect_to login_path, notice: 'Logged out!'
    end
  end
end
