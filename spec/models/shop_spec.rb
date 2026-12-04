require "rails_helper"

RSpec.describe Shop do
  it "requires a name" do
    expect(build(:shop, name: "")).not_to be_valid
  end

  it "removes its users when deleted" do
    shop = create(:shop)
    create(:user, shop: shop)

    expect { shop.destroy }.to change(User, :count).by(-1)
  end

  it "builds a unique slug from the name" do
    first = create(:shop, name: "Corner Store")
    second = create(:shop, name: "Corner Store")

    expect(first.slug).to eq("corner-store")
    expect(second.slug).to match(/\Acorner-store-\h{6}\z/)
  end

  it "rejects slugs with spaces or capitals" do
    expect(build(:shop, slug: "Bad Slug")).not_to be_valid
  end
end
