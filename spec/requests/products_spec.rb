require "rails_helper"

RSpec.describe "Products" do
  let(:shop) { create(:shop) }
  let(:product_params) { { product: { title: "Hoodie", sku: "HOOD-1", price: "45.00", stock: 3 } } }

  context "as staff" do
    let(:staff) { create(:user, shop: shop) }
    let!(:own_product) { create(:product, shop: shop, title: "Own Tee") }
    let!(:foreign_product) { create(:product, title: "Foreign Tee") }

    before { sign_in(staff) }

    it "lists only the shop's products" do
      get products_path

      expect(response.body).to include("Own Tee")
      expect(response.body).not_to include("Foreign Tee")
      expect(response.body).not_to include("New product")
    end

    it "returns 404 for another shop's product" do
      get product_path(foreign_product)

      expect(response).to have_http_status(:not_found)
    end

    it "cannot open the new product page" do
      get new_product_path

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You don't have permission to do that.")
    end

    it "cannot create or update products" do
      expect { post products_path, params: product_params }.not_to change(Product, :count)

      patch product_path(own_product), params: { product: { stock: 0 } }
      expect(own_product.reload.stock).to eq(10)
    end
  end

  context "as a manager" do
    let(:manager) { create(:user, :manager, shop: shop) }

    before { sign_in(manager) }

    it "creates a product with the price in cents" do
      post products_path, params: product_params

      product = shop.products.sole
      expect(response).to redirect_to(product_path(product))
      expect(product.price_cents).to eq(4_500)
    end

    it "uploads a product image" do
      post products_path, params: product_params.deep_merge(product: { image: fixture_file_upload("hoodie.png", "image/png") })

      product = shop.products.sole
      expect(product.image).to be_attached

      get product_path(product)
      expect(response.body).to include("<img")
    end

    it "rejects a file that is not an image" do
      post products_path, params: product_params.deep_merge(product: { image: fixture_file_upload("notes.txt", "text/plain") })

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Image must be a PNG, JPEG, WebP or GIF")
      expect(Product.count).to eq(0)
    end

    it "shows validation errors" do
      post products_path, params: { product: { title: "", sku: "X", price: "-1", stock: 1 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Title can&#39;t be blank")
    end

    it "updates a product" do
      product = create(:product, shop: shop)

      patch product_path(product), params: { product: { stock: 42 } }

      expect(product.reload.stock).to eq(42)
    end

    it "cannot update another shop's product" do
      foreign_product = create(:product)

      patch product_path(foreign_product), params: { product: { stock: 0 } }

      expect(response).to have_http_status(:not_found)
      expect(foreign_product.reload.stock).to eq(10)
    end

    it "cannot delete a product" do
      product = create(:product, shop: shop)

      expect { delete product_path(product) }.not_to change(Product, :count)
    end
  end

  context "as an admin" do
    let(:admin) { create(:user, :admin, shop: shop) }

    before { sign_in(admin) }

    it "deletes a product" do
      product = create(:product, shop: shop)

      expect { delete product_path(product) }.to change(Product, :count).by(-1)
    end

    it "keeps a product that has orders" do
      product = create(:product, shop: shop)
      Orders::Place.new(shop, { customer_email: "a@example.com", items: [ { product_id: product.id, quantity: 1 } ] }).call

      expect { delete product_path(product) }.not_to change(Product, :count)
      expect(flash[:alert]).to be_present
    end
  end
end
