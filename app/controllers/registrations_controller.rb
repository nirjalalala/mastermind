# Handles new account creation (sign-up).
# Distinct from SessionsController (sign-in) because the intent is different:
# here we CREATE a user row, not just authenticate an existing one.
class RegistrationsController < ApplicationController
  allow_unauthenticated_access only: [:new, :create]

  # GET /register
  def new
    @user = User.new
  end

  # POST /register
  def create
    @user = User.new(registration_params)

    if @user.save
      # Log the new user in immediately after sign-up — no separate sign-in step needed.
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome, #{@user.username}!"
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  # Strong parameters: explicitly whitelist what can come from the form.
  # This prevents mass-assignment attacks where someone posts extra fields
  # like admin: true.
  def registration_params
    params.require(:user).permit(:username, :email_address, :password, :password_confirmation)
  end
end
