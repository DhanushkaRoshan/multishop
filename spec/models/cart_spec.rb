require "rails_helper"

RSpec.describe Cart do
  let(:shop) { create(:shop) }
  let(:session) { {} }
  let(:cart) { described_class.new(session, shop) }
  let(:tee) { create(:product, shop: shop, price_cents: 2_000, stock: 3) }

  it "adds products and totals them" do
    cart.add(tee)
    cart.add(tee)

    expect(cart.count).to eq(2)
    expect(cart.total_cents).to eq(4_000)
  end

  it "never holds more than the stock" do
    cart.add(tee, 10)

    expect(cart.lines.sole.quantity).to eq(3)
  end

  it "removes a product when its quantity is set to zero" do
    cart.add(tee)
    cart.update(tee, 0)

    expect(cart).to be_empty
  end

  it "keeps a separate cart for each shop" do
    cart.add(tee)

    expect(described_class.new(session, create(:shop))).to be_empty
  end

  it "skips products that were deleted" do
    cart.add(tee)
    tee.destroy

    expect(described_class.new(session, shop)).to be_empty
  end
end
