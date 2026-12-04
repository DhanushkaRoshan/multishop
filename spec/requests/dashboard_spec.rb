require "rails_helper"

RSpec.describe "Dashboard" do
  let(:shop) { create(:shop) }

  before { create(:order, shop: shop, status: :paid, total_cents: 12_345) }

  it "shows revenue to managers" do
    sign_in(create(:user, :manager, shop: shop))
    get root_path

    expect(response.body).to include("Paid revenue")
  end

  it "hides revenue from staff" do
    sign_in(create(:user, shop: shop))
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Paid revenue")
  end
end
