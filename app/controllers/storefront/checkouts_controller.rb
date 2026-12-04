module Storefront
  class CheckoutsController < BaseController
    rate_limit to: 10, within: 1.minute, only: :create, with: -> { redirect_to storefront_cart_path(params[:shop_slug]), alert: "Too many attempts, try again in a minute." }

    before_action :require_items, only: [ :new, :create ]

    def new
      @idempotency_key = SecureRandom.uuid
    end

    def create
      order = Orders::Place.new(@shop, { customer_email: params[:customer_email], items: cart.to_order_items }, params[:idempotency_key]).call
      redirect_to Orders::StartCheckout.new(order, success_url: success_url, cancel_url: cancel_url(order)).call, allow_other_host: true
    rescue Orders::Place::OutOfStockError, Orders::Place::InvalidOrderError, ActiveRecord::RecordInvalid => e
      redirect_to storefront_cart_path(@shop.slug), alert: e.message
    rescue Stripe::StripeError => e
      Rails.logger.error("Stripe checkout failed: #{e.message}")
      Orders::Cancel.new(order).call if order&.pending?
      redirect_to storefront_cart_path(@shop.slug), alert: "We couldn't start the payment. Please try again."
    end

    def success
      @order = @shop.orders.includes(order_items: :product).find_by!(stripe_checkout_session_id: params[:session_id])
      cart.clear
    end

    def cancel
      order = @shop.orders.find_signed(params[:order], purpose: :checkout)

      if order&.pending?
        expire_stripe_session(order)
        Orders::Cancel.new(order).call
      end

      redirect_to storefront_cart_path(@shop.slug), notice: "Payment cancelled. Your cart is still here."
    end

    private

    def require_items
      redirect_to storefront_cart_path(@shop.slug), alert: "Your cart is empty." if cart.empty?
    end

    # Stripe swaps in the real session id, so the braces must not be URL-escaped.
    def success_url
      "#{success_storefront_checkout_url(@shop.slug)}?session_id={CHECKOUT_SESSION_ID}"
    end

    def cancel_url(order)
      cancel_storefront_checkout_url(@shop.slug, order: order.signed_id(purpose: :checkout, expires_in: 1.day))
    end

    def expire_stripe_session(order)
      Stripe::Checkout::Session.expire(order.stripe_checkout_session_id) if order.stripe_checkout_session_id
    rescue Stripe::StripeError => e
      Rails.logger.warn("Could not expire Stripe session for order #{order.id}: #{e.message}")
    end
  end
end
