class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  helper_method :current_user, :current_shop

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  def current_user
    Current.user
  end

  def current_shop
    current_user&.shop
  end

  def user_not_authorized
    redirect_to root_path, alert: "You don't have permission to do that."
  end

  def without_blank_password(permitted)
    permitted[:password].blank? ? permitted.except(:password, :password_confirmation) : permitted
  end
end
