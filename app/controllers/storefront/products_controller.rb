module Storefront
  class ProductsController < BaseController
    def index
      @query = params[:q].to_s.strip
      @products = @shop.products.with_attached_image.order(:title)
      @products = @products.where("title ILIKE :q OR sku ILIKE :q", q: "%#{Product.sanitize_sql_like(@query)}%") if @query.present?
    end

    def show
      @product = @shop.products.find(params[:id])
    end
  end
end
