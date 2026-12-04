require "rails_helper"

RSpec.describe "Storefront" do
  let(:shop) { create(:shop, name: "Corner Store") }
  let!(:hoodie) { create(:product, shop: shop, title: "Hoodie", price_cents: 4_500, stock: 2) }
  let(:stripe_session) { double(id: "cs_123", url: "https://checkout.stripe.com/c/cs_123") }

  def add_to_cart(product, quantity = 1)
    post storefront_cart_items_path(shop.slug), params: { product_id: product.id, quantity: quantity }
  end

  def checkout(email: "buyer@example.com", key: SecureRandom.uuid)
    post storefront_checkout_path(shop.slug), params: { customer_email: email, idempotency_key: key }
  end

  before { allow(Stripe::Checkout::Session).to receive(:create).and_return(stripe_session) }

  it "shows the shop's products without signing in" do
    create(:product, title: "Foreign Hat")

    get storefront_root_path(shop.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Hoodie", "$45.00")
    expect(response.body).not_to include("Foreign Hat")
  end

  it "filters products by a search term" do
    create(:product, shop: shop, title: "Wool Scarf")

    get storefront_root_path(shop.slug), params: { q: "hood" }

    expect(response.body).to include("Hoodie", "1 result")
    expect(response.body).not_to include("Wool Scarf")
  end

  it "shows product images in the store" do
    hoodie.image.attach(fixture_file_upload("hoodie.png", "image/png"))

    get storefront_root_path(shop.slug)

    expect(response.body).to include('alt="Hoodie"')
  end

  it "returns 404 for an unknown shop or another shop's product" do
    get storefront_root_path("no-such-shop")
    expect(response).to have_http_status(:not_found)

    get storefront_product_path(shop.slug, create(:product))
    expect(response).to have_http_status(:not_found)
  end

  it "adds, updates and removes cart items" do
    add_to_cart(hoodie)
    follow_redirect!
    expect(response.body).to include("Hoodie added to your cart.", "$45.00")

    patch storefront_cart_item_path(shop.slug, hoodie), params: { quantity: 2 }
    follow_redirect!
    expect(response.body).to include("$90.00")

    delete storefront_cart_item_path(shop.slug, hoodie)
    follow_redirect!
    expect(response.body).to include("Your cart is empty.")
  end

  it "sends an empty cart back from checkout" do
    get new_storefront_checkout_path(shop.slug)

    expect(response).to redirect_to(storefront_cart_path(shop.slug))
  end

  it "places a pending order and redirects to Stripe" do
    add_to_cart(hoodie, 2)
    checkout

    order = shop.orders.sole
    expect(response).to redirect_to("https://checkout.stripe.com/c/cs_123")
    expect(order).to be_pending
    expect(order.stripe_checkout_session_id).to eq("cs_123")
    expect(hoodie.reload.stock).to eq(0)
  end

  it "shows an error when the email is invalid" do
    add_to_cart(hoodie)
    checkout(email: "not-an-email")

    expect(response).to redirect_to(storefront_cart_path(shop.slug))
    expect(Order.count).to eq(0)
    expect(hoodie.reload.stock).to eq(2)
  end

  it "cancels the order and returns stock when Stripe fails" do
    allow(Stripe::Checkout::Session).to receive(:create).and_raise(Stripe::APIConnectionError, "down")
    add_to_cart(hoodie)

    checkout

    expect(response).to redirect_to(storefront_cart_path(shop.slug))
    expect(shop.orders.sole).to be_cancelled
    expect(hoodie.reload.stock).to eq(2)
  end

  it "shows the order and empties the cart after payment" do
    add_to_cart(hoodie)
    checkout

    get success_storefront_checkout_path(shop.slug, session_id: "cs_123")

    expect(response.body).to include("Thank you for your order!")
    get storefront_cart_path(shop.slug)
    expect(response.body).to include("Your cart is empty.")
  end

  it "cancels the order and keeps the cart when the customer cancels payment" do
    allow(Stripe::Checkout::Session).to receive(:expire)
    add_to_cart(hoodie)
    checkout
    order = shop.orders.sole

    get cancel_storefront_checkout_path(shop.slug, order: order.signed_id(purpose: :checkout))

    expect(order.reload).to be_cancelled
    expect(hoodie.reload.stock).to eq(2)
    expect(Stripe::Checkout::Session).to have_received(:expire).with("cs_123")
    follow_redirect!
    expect(response.body).to include("Hoodie")
  end

  it "ignores a cancel link that was tampered with" do
    order = create(:order, shop: shop)

    get cancel_storefront_checkout_path(shop.slug, order: order.id)

    expect(order.reload).to be_pending
  end
end
