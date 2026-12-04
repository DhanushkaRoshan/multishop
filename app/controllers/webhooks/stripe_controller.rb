module Webhooks
  class StripeController < ActionController::API
    before_action :verify_signature

    def create
      payload = JSON.parse(request.raw_post)
      event = WebhookEvent.find_by(provider: "stripe", external_id: payload["id"])

      if event
        ProcessWebhookEventJob.perform_async(event.id) unless event.processed?
        head :ok
      else
        event = WebhookEvent.create!(provider: "stripe", external_id: payload["id"], event_type: payload["type"], payload: payload)
        ProcessWebhookEventJob.perform_async(event.id)
        head :accepted
      end
    rescue ActiveRecord::RecordNotUnique
      head :ok
    rescue JSON::ParserError
      head :bad_request
    end

    private

    def verify_signature
      secret = Rails.configuration.x.stripe_webhook_secret
      return head(:unauthorized) if secret.blank?

      Stripe::Webhook::Signature.verify_header(request.raw_post, request.headers["Stripe-Signature"].to_s, secret, tolerance: Stripe::Webhook::DEFAULT_TOLERANCE)
    rescue Stripe::SignatureVerificationError
      head :unauthorized
    end
  end
end
