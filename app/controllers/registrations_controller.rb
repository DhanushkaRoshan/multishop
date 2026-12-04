class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_registration_path, alert: "Try again later." }

  def new
    @shop = Shop.new
    @user = @shop.users.new
  end

  def create
    @shop = Shop.new(name: params.dig(:shop, :name))
    @user = @shop.users.new(user_params.merge(role: :admin))

    if @shop.save
      start_new_session_for @user
      redirect_to root_path, notice: "Welcome! Your shop is ready."
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def user_params
    params.require(:user).permit(:name, :email_address, :password, :password_confirmation)
  end
end
