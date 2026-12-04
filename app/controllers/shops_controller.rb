class ShopsController < ApplicationController
  before_action :set_shop

  def edit
  end

  def update
    if @shop.update(params.require(:shop).permit(:name, :slug))
      redirect_to edit_shop_path, notice: "Shop settings saved."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_shop
    @shop = authorize current_shop
  end
end
