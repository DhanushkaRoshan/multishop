require "rails_helper"

RSpec.describe Orders::StartCheckout do
  let(:product) { create(:product, title: "Hoodie", price_cents: 4_500, stock: 5) }
  let(:order) { Orders::Place.new(product.shop, { customer_email: "buyer@example.com", items: [ { product_id: product.id, quantity: 2 } ] }).call }
  let(:service) { described_class.new(order, success_url: "https://shop.test/success", cancel_url: "https://shop.test/cancel") }

  it "creates a Stripe Checkout session with the order's items" do
    allow(Stripe::Checkout::Session).to receive(:create).and_return(double(id: "cs_123", url: "https://checkout.stripe.com/c/cs_123"))

    expect(service.call).to eq("https://checkout.stripe.com/c/cs_123")
    expect(order.reload.stripe_checkout_session_id).to eq("cs_123")
    expect(Stripe::Checkout::Session).to have_received(:create).with(hash_including(
      mode: "payment",
      customer_email: "buyer@example.com",
      metadata: { order_id: order.id },
      line_items: [ { quantity: 2, price_data: { currency: "usd", unit_amount: 4_500, product_data: { name: "Hoodie" } } } ]
    ))
  end

  it "reuses the existing session when the order already has one" do
    order.update!(stripe_checkout_session_id: "cs_existing")
    allow(Stripe::Checkout::Session).to receive(:retrieve).with("cs_existing").and_return(double(url: "https://checkout.stripe.com/c/cs_existing"))
    allow(Stripe::Checkout::Session).to receive(:create)

    expect(service.call).to eq("https://checkout.stripe.com/c/cs_existing")
    expect(Stripe::Checkout::Session).not_to have_received(:create)
  end
end
