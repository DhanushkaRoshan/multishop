require "rails_helper"

RSpec.describe ProductPolicy do
  subject { described_class }

  let(:shop) { create(:shop) }
  let(:product) { create(:product, shop: shop) }
  let(:admin) { create(:user, :admin, shop: shop) }
  let(:manager) { create(:user, :manager, shop: shop) }
  let(:staff) { create(:user, shop: shop) }

  permissions :show? do
    it { is_expected.to permit(staff, product) }
    it { is_expected.not_to permit(create(:user, :admin), product) }
  end

  permissions :create?, :update? do
    it { is_expected.to permit(admin, product) }
    it { is_expected.to permit(manager, product) }
    it { is_expected.not_to permit(staff, product) }
  end

  permissions :destroy? do
    it { is_expected.to permit(admin, product) }
    it { is_expected.not_to permit(manager, product) }
  end

  it "scopes products to the user's shop" do
    product
    create(:product)

    expect(described_class::Scope.new(staff, Product).resolve).to eq([ product ])
  end
end
