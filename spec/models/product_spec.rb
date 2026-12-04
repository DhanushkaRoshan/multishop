require "rails_helper"

RSpec.describe Product do
  it "blocks negative stock in the database even when validations are skipped" do
    product = create(:product, stock: 1)

    expect { product.update_column(:stock, -1) }.to raise_error(ActiveRecord::CheckViolation)
  end

  it "allows the same SKU in different shops but not in the same shop" do
    product = create(:product, sku: "TSHIRT")

    expect(build(:product, sku: "TSHIRT")).to be_valid
    expect(build(:product, sku: "TSHIRT", shop: product.shop)).not_to be_valid
  end

  it "converts a price in dollars to cents" do
    product = build(:product, price: "12.99")

    expect(product.price_cents).to eq(1_299)
    expect(product.price).to eq("12.99")
  end

  it "is invalid when the price is not a number" do
    expect(build(:product, price: "abc")).not_to be_valid
  end

  describe "image" do
    let(:product) { create(:product) }

    it "accepts a PNG" do
      product.image.attach(fixture_file_upload("hoodie.png", "image/png"))

      expect(product).to be_valid
    end

    it "rejects files that are not images" do
      product.image.attach(fixture_file_upload("notes.txt", "text/plain"))

      expect(product).not_to be_valid
      expect(product.errors[:image]).to include("must be a PNG, JPEG, WebP or GIF")
    end

    it "removes the image when asked" do
      product.update!(image: fixture_file_upload("hoodie.png", "image/png"))

      product.update!(remove_image: true)

      expect(product.reload.image).not_to be_attached
    end

    it "keeps a newly uploaded image even when remove is ticked" do
      product.update!(image: fixture_file_upload("hoodie.png", "image/png"), remove_image: true)

      expect(product.reload.image).to be_attached
    end
  end
end
