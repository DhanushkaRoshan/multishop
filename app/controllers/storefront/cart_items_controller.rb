module Storefront
  class CartItemsController < BaseController
    before_action :set_product

    def create
      cart.add(@product, params.fetch(:quantity, 1))
      redirect_to storefront_cart_path(@shop.slug), notice: "#{@product.title} added to your cart."
    end

    def update
      cart.update(@product, params[:quantity])
      redirect_to storefront_cart_path(@shop.slug)
    end

    def destroy
      cart.remove(@product)
      redirect_to storefront_cart_path(@shop.slug), notice: "#{@product.title} removed from your cart."
    end

    private

    def set_product
      @product = @shop.products.find(params[:product_id])
    end
  end
end
