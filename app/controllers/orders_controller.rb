class OrdersController < ApplicationController
  before_action :set_order, only: [ :show, :cancel ]

  def index
    authorize Order
    @orders = policy_scope(Order).order(id: :desc)
    @orders = @orders.where(status: params[:status]) if Order.statuses.key?(params[:status])
  end

  def show
  end

  def new
    authorize Order
    @idempotency_key = SecureRandom.uuid
    load_products
  end

  def create
    authorize Order
    order = Orders::Place.new(current_shop, place_params, params[:idempotency_key]).call
    redirect_to order, notice: "Order ##{order.id} placed."
  rescue Orders::Place::OutOfStockError, Orders::Place::InvalidOrderError, ActiveRecord::RecordInvalid => e
    @idempotency_key = params[:idempotency_key]
    load_products
    flash.now[:alert] = e.message
    render :new, status: :unprocessable_content
  end

  def cancel
    Orders::Cancel.new(@order).call
    redirect_to @order, notice: "Order cancelled and stock returned."
  rescue Orders::Cancel::NotCancellableError => e
    redirect_to @order, alert: e.message
  end

  private

  def set_order
    @order = authorize policy_scope(Order).includes(order_items: :product).find(params[:id])
  end

  def load_products
    @products = policy_scope(Product).in_stock.order(:title)
  end

  def order_params
    params.require(:order).permit(:customer_email, quantities: {})
  end

  def place_params
    items = order_params.fetch(:quantities, {}).to_h.filter_map do |product_id, quantity|
      { product_id: product_id, quantity: quantity } if quantity.to_i.positive?
    end

    { customer_email: order_params[:customer_email], items: items }
  end
end
