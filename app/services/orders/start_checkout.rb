module Orders
  class StartCheckout
    def initialize(order, success_url:, cancel_url:)
      @order = order
      @success_url = success_url
      @cancel_url = cancel_url
    end

    def call
      return Stripe::Checkout::Session.retrieve(@order.stripe_checkout_session_id).url if @order.stripe_checkout_session_id

      session = Stripe::Checkout::Session.create(session_params)
      @order.update!(stripe_checkout_session_id: session.id)
      session.url
    end

    private

    def session_params
      {
        mode: "payment",
        customer_email: @order.customer_email,
        client_reference_id: @order.id,
        metadata: { order_id: @order.id },
        expires_at: 1.hour.from_now.to_i,
        success_url: @success_url,
        cancel_url: @cancel_url,
        line_items: line_items
      }
    end

    def line_items
      @order.order_items.includes(:product).map do |item|
        {
          quantity: item.quantity,
          price_data: {
            currency: Rails.configuration.x.stripe_currency,
            unit_amount: item.unit_price_cents,
            product_data: { name: item.product.title }
          }
        }
      end
    end
  end
end
