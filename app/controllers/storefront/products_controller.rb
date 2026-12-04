module Storefront
  class ProductsController < BaseController
    def index
      @products = @shop.products.with_attached_image.order(:title)
    end

    def show
      @product = @shop.products.find(params[:id])
    end
  end
end
