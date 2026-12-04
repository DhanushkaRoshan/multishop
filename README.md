# MultiShop

A multi-tenant e-commerce app built with Ruby on Rails. Each shop gets a public store where customers pay with Stripe, and a back office where its team manages products and orders.

**Stack:** Rails 8.1 · HAML · Pundit · Stripe Checkout · PostgreSQL · Sidekiq · RSpec

## Key features

- **Customer store.** Every shop has a store at `/store/<slug>` with a cart and checkout. Customers pay on Stripe's hosted Checkout page, so card details never touch this app.
- **Product images.** Managers upload a PNG, JPEG, WebP or GIF (up to 5 MB) with Active Storage. Files are saved in `storage/` locally; switch `config.active_storage.service` to S3 or similar in production.
- **Role based permissions.** Users are `admin`, `manager` or `staff`. Each page is guarded by a [Pundit policy](app/policies), and the navigation hides links the user can't use.
- **Order cancellation.** [`Orders::Cancel`](app/services/orders/cancel.rb) returns stock and is safe to call twice. Paid orders can't be cancelled.
- **Safe retries for orders.** The order form carries an idempotency key, so a double submit returns the original order instead of creating a new one.
- **Login and tenant isolation.** Email and password sign in using Rails' built-in authentication, with password reset by email. Every query goes through a policy scope limited to the user's shop, so another shop's records return 404.
- **Safe webhook handling.** [`Webhooks::StripeController`](app/controllers/webhooks/stripe_controller.rb) checks Stripe's signature, ignores duplicate events, and hands work to [`ProcessWebhookEventJob`](app/jobs/process_webhook_event_job.rb), which marks orders paid or releases their stock when a checkout expires. Processing the same event twice does nothing extra, and failed jobs are retried by Sidekiq.
- **No overselling.** [`Orders::Place`](app/services/orders/place.rb) locks each product row (`SELECT ... FOR UPDATE`) inside one transaction before reducing stock. A `CHECK (stock >= 0)` constraint backs this up. [`place_concurrency_spec.rb`](spec/services/orders/place_concurrency_spec.rb) proves it: four buyers race for the last unit and only one succeeds.

## Data model

```
Shop ─┬─< User ──< Session
      ├─< Product ─┐
      │            │
      └─< Order ──<┴ OrderItem      WebhookEvent
```

Prices are stored in cents.

## Running locally

Requirements: Ruby 3.4 and Docker.

```bash
cp .env.example .env                       # then set your passwords and secrets
docker compose up -d                       # PostgreSQL and Redis
bundle install
bin/rails db:setup                         # prints demo logins and store links
bin/rails server                           # http://localhost:3000
bundle exec sidekiq -C config/sidekiq.yml  # background jobs
```

Run the tests:

```bash
bundle exec rspec
```

## Roles

| | Admin | Manager | Staff |
|---|:-:|:-:|:-:|
| View dashboard, products and orders | ✓ | ✓ | ✓ |
| Place orders | ✓ | ✓ | ✓ |
| See revenue | ✓ | ✓ | |
| Create and edit products | ✓ | ✓ | |
| Cancel pending orders | ✓ | ✓ | |
| Delete products | ✓ | | |
| Manage team and shop settings | ✓ | | |

Anyone can create a new shop at `/registration/new` and becomes its admin. The seeds create an admin, a manager and a staff user for each demo shop (password `password123`).

## Stripe setup

1. Copy your **test** secret key from https://dashboard.stripe.com/test/apikeys into `STRIPE_SECRET_KEY` in `.env`.
2. Install the [Stripe CLI](https://docs.stripe.com/stripe-cli), then forward webhooks to your app:

   ```bash
   stripe login
   stripe listen --forward-to localhost:3000/webhooks/stripe
   ```

3. Put the `whsec_...` secret it prints into `STRIPE_WEBHOOK_SECRET`, then restart the Rails server and Sidekiq.
4. Open a store, add something to the cart and pay with the test card `4242 4242 4242 4242`, any future date and any CVC.

### How a payment flows

1. Checkout creates a **pending** order (stock is reserved) and redirects to Stripe.
2. Stripe sends `checkout.session.completed` to `/webhooks/stripe` and the order becomes **paid**.
3. If the customer clicks back, or the session expires after an hour, the order is **cancelled** and the stock returns.

All payments go to the single Stripe account in `.env`. Paying each shop separately would need [Stripe Connect](https://docs.stripe.com/connect).
