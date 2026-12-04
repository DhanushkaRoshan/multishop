require "rails_helper"

RSpec.describe ProcessWebhookEventJob do
  let(:product) { create(:product, stock: 5) }
  let(:order) do
    Orders::Place.new(product.shop, { customer_email: "buyer@example.com", items: [ { product_id: product.id, quantity: 2 } ] }).call.tap do |order|
      order.update!(stripe_checkout_session_id: "cs_current")
    end
  end

  def stripe_event(type, session_id: "cs_current", payment_status: "paid")
    create(:webhook_event, event_type: type, payload: {
      "type" => type,
      "data" => { "object" => { "id" => session_id, "payment_status" => payment_status, "metadata" => { "order_id" => order.id.to_s } } }
    })
  end

  it "marks the order paid and the event processed" do
    event = stripe_event("checkout.session.completed")

    described_class.new.perform(event.id)

    expect(order.reload).to be_paid
    expect(order.paid_at).to be_present
    expect(event.reload).to be_processed
  end

  it "waits for async payments that are not paid yet" do
    described_class.new.perform(stripe_event("checkout.session.completed", payment_status: "unpaid").id)
    expect(order.reload).to be_pending

    described_class.new.perform(stripe_event("checkout.session.async_payment_succeeded").id)
    expect(order.reload).to be_paid
  end

  it "does nothing the second time the same event is processed" do
    event = stripe_event("checkout.session.completed")
    described_class.new.perform(event.id)
    first_paid_at = order.reload.paid_at

    described_class.new.perform(event.id)

    expect(order.reload.paid_at).to eq(first_paid_at)
  end

  it "does not mark a cancelled order as paid" do
    order.update!(status: :cancelled)

    described_class.new.perform(stripe_event("checkout.session.completed").id)

    expect(order.reload).to be_cancelled
  end

  it "cancels the order and returns stock when the checkout session expires" do
    described_class.new.perform(stripe_event("checkout.session.expired").id)

    expect(order.reload).to be_cancelled
    expect(product.reload.stock).to eq(5)
  end

  it "ignores the expiry of an older session for the same order" do
    described_class.new.perform(stripe_event("checkout.session.expired", session_id: "cs_old").id)

    expect(order.reload).to be_pending
  end

  it "leaves the event unprocessed when handling fails, so Sidekiq retries it" do
    event = create(:webhook_event, event_type: "checkout.session.completed",
      payload: { "data" => { "object" => { "payment_status" => "paid", "metadata" => { "order_id" => "0" } } } })

    expect { described_class.new.perform(event.id) }.to raise_error(ActiveRecord::RecordNotFound)
    expect(event.reload).not_to be_processed
  end

  it "ignores event types it does not handle" do
    event = stripe_event("customer.created")

    described_class.new.perform(event.id)

    expect(order.reload).to be_pending
    expect(event.reload).to be_processed
  end
end
