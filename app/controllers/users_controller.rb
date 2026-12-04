class UsersController < ApplicationController
  before_action :set_user, only: [ :edit, :update, :destroy ]

  def index
    authorize User
    @users = policy_scope(User).order(:name)
  end

  def new
    @user = authorize current_shop.users.new
  end

  def create
    @user = authorize current_shop.users.new(user_params)

    if @user.save
      redirect_to users_path, notice: "#{@user.name} was added to the team."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @user.update(without_blank_password(user_params))
      redirect_to users_path, notice: "#{@user.name} was updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @user.destroy
    redirect_to users_path, notice: "#{@user.name} was removed."
  end

  private

  def set_user
    @user = authorize policy_scope(User).find(params[:id])
  end

  def user_params
    permitted = params.require(:user).permit(:name, :email_address, :password, :password_confirmation)
    role = params[:user][:role]
    role.in?(User.roles.keys) ? permitted.merge(role: role) : permitted
  end
end
