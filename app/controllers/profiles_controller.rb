class ProfilesController < ApplicationController
  def edit
    @user = current_user
  end

  def update
    @user = current_user

    if @user.update(without_blank_password(profile_params))
      redirect_to edit_profile_path, notice: "Your profile was updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def profile_params
    params.require(:user).permit(:name, :email_address, :password, :password_confirmation)
  end
end
