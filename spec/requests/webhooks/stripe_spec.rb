require "rails_helper"

RSpec.describe "Stripe webhooks" do
  let(:secret) { "whsec_test" }
  let(:order) { create(:order) }
  let(:body) do
    { id: "evt_123", type: "checkout.session.completed",
      data: { object: { id: "cs_123", payment_status: "paid", metadata: { order_id: order.id.to_s } } } }.to_json
  end

  around do |example|
    original = Rails.configuration.x.stripe_webhook_secret
    Rails.configuration.x.stripe_webhook_secret = secret
    example.run
  ensure
    Rails.configuration.x.stripe_webhook_secret = original
  end

  def deliver(payload = body, signature: sign(payload))
    post "/webhooks/stripe", params: payload, headers: { "Content-Type" => "application/json", "Stripe-Signature" => signature }
  end

  def sign(payload, timestamp: Time.now)
    signature = Stripe::Webhook::Signature.compute_signature(timestamp, payload, secret)
    Stripe::Webhook::Signature.generate_header(timestamp, signature)
  end

  it "rejects a request with a bad signature" do
    deliver(signature: "t=1,v1=forged")

    expect(response).to have_http_status(:unauthorized)
    expect(WebhookEvent.count).to eq(0)
  end

  it "rejects an old signature to stop replays" do
    deliver(signature: sign(body, timestamp: 1.hour.ago))

    expect(response).to have_http_status(:unauthorized)
  end

  it "stores the event and enqueues processing" do
    deliver

    expect(response).to have_http_status(:accepted)
    event = WebhookEvent.sole
    expect(event).to have_attributes(provider: "stripe", external_id: "evt_123", event_type: "checkout.session.completed")
    expect(ProcessWebhookEventJob.jobs.map { |job| job["args"] }).to eq([ [ event.id ] ])
  end

  it "accepts a duplicate delivery without storing or processing it again" do
    deliver
    ProcessWebhookEventJob.drain

    deliver

    expect(response).to have_http_status(:ok)
    expect(WebhookEvent.count).to eq(1)
    expect(ProcessWebhookEventJob.jobs).to be_empty
    expect(order.reload).to be_paid
  end

  it "re-enqueues a duplicate whose first delivery was never processed" do
    deliver
    Sidekiq::Job.clear_all # simulate the job being lost

    deliver

    expect(response).to have_http_status(:ok)
    expect(ProcessWebhookEventJob.jobs.size).to eq(1)
  end

  it "rejects malformed payloads" do
    deliver("not json")

    expect(response).to have_http_status(:bad_request)
  end
end
