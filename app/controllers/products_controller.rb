class ProductsController < ApplicationController
  before_action :set_product, only: [ :show, :edit, :update, :destroy ]

  def index
    authorize Product
    @products = policy_scope(Product).with_attached_image.order(:title)
  end

  def show
  end

  def new
    @product = authorize current_shop.products.new
  end

  def create
    @product = authorize current_shop.products.new(product_params)

    if @product.save
      redirect_to @product, notice: "Product created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @product.update(product_params)
      redirect_to @product, notice: "Product updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    if @product.destroy
      redirect_to products_path, notice: "Product deleted."
    else
      redirect_to @product, alert: @product.errors.full_messages.to_sentence
    end
  end

  private

  def set_product
    @product = authorize policy_scope(Product).find(params[:id])
  end

  def product_params
    params.require(:product).permit(:title, :sku, :price, :stock, :image, :remove_image)
  end
end
