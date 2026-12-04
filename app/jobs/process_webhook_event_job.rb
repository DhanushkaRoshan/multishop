class ProcessWebhookEventJob
  include Sidekiq::Job
  sidekiq_options queue: "webhooks", retry: 10

  def perform(webhook_event_id)
    event = WebhookEvent.find(webhook_event_id)

    event.with_lock do
      unless event.processed?
        handle(event)
        event.update!(processed_at: Time.current)
      end
    end
  end

  private

  def handle(event)
    session = event.payload.dig("data", "object")

    case event.event_type
    when "checkout.session.completed", "checkout.session.async_payment_succeeded"
      mark_order_paid(session) if session["payment_status"] == "paid"
    when "checkout.session.expired", "checkout.session.async_payment_failed"
      release_order(session)
    end
  end

  def find_order(session)
    Order.find(session.dig("metadata", "order_id"))
  end

  def mark_order_paid(session)
    order = find_order(session)

    order.with_lock do
      if order.pending?
        order.update!(status: :paid, paid_at: Time.current)
      elsif order.cancelled?
        Rails.logger.warn("Order #{order.id} was paid after it was cancelled, refund Stripe session #{session['id']}")
      end
    end
  end

  # An older session for the same order can expire while a newer one gets paid, so only release the current one.
  def release_order(session)
    order = find_order(session)
    Orders::Cancel.new(order).call if order.pending? && order.stripe_checkout_session_id == session["id"]
  end
end
