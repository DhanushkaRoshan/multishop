require "rails_helper"

RSpec.describe "Orders" do
  let(:shop) { create(:shop) }
  let(:product) { create(:product, shop: shop, price_cents: 3_000, stock: 2) }
  let(:staff) { create(:user, shop: shop) }
  let(:manager) { create(:user, :manager, shop: shop) }

  def place_order(quantity:, key: SecureRandom.uuid)
    post orders_path, params: {
      idempotency_key: key,
      order: { customer_email: "buyer@example.com", quantities: { product.id => quantity } }
    }
  end

  context "as staff" do
    before { sign_in(staff) }

    it "places an order" do
      place_order(quantity: 2)

      order = shop.orders.sole
      expect(response).to redirect_to(order_path(order))
      expect(order.total_cents).to eq(6_000)
      expect(product.reload.stock).to eq(0)
    end

    it "shows an error when there is not enough stock" do
      place_order(quantity: 3)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Not enough stock for #{product.sku}")
    end

    it "shows an error when no quantity is chosen" do
      place_order(quantity: 0)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Order must have at least one item")
    end

    it "does not create a second order when the form is submitted twice" do
      2.times { place_order(quantity: 1, key: "form-1") }

      expect(shop.orders.count).to eq(1)
      expect(product.reload.stock).to eq(1)
    end

    it "filters orders by status" do
      create(:order, shop: shop, customer_email: "pending@example.com")
      create(:order, shop: shop, customer_email: "paid@example.com", status: :paid)

      get orders_path(status: "paid")

      expect(response.body).to include("paid@example.com")
      expect(response.body).not_to include("pending@example.com")
    end

    it "cannot cancel an order" do
      place_order(quantity: 2)
      order = shop.orders.sole

      post cancel_order_path(order)

      expect(response).to redirect_to(root_path)
      expect(order.reload).to be_pending
    end

    it "hides another shop's orders" do
      foreign_order = create(:order)

      get order_path(foreign_order)

      expect(response).to have_http_status(:not_found)
    end
  end

  context "as a manager" do
    before { sign_in(manager) }

    it "cancels an order and restocks" do
      place_order(quantity: 2)
      order = shop.orders.sole

      post cancel_order_path(order)

      expect(response).to redirect_to(order_path(order))
      expect(order.reload).to be_cancelled
      expect(product.reload.stock).to eq(2)
    end

    it "cannot cancel another shop's order" do
      foreign_order = create(:order)

      post cancel_order_path(foreign_order)

      expect(response).to have_http_status(:not_found)
    end
  end
end
