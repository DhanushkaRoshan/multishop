require "rails_helper"

RSpec.describe OrderPolicy do
  subject { described_class }

  let(:shop) { create(:shop) }
  let(:order) { create(:order, shop: shop) }
  let(:manager) { create(:user, :manager, shop: shop) }
  let(:staff) { create(:user, shop: shop) }

  permissions :index?, :create? do
    it { is_expected.to permit(staff, Order) }
  end

  permissions :show? do
    it { is_expected.to permit(staff, order) }
    it { is_expected.not_to permit(create(:user, :admin), order) }
  end

  permissions :cancel? do
    it { is_expected.to permit(manager, order) }
    it { is_expected.not_to permit(staff, order) }
    it { is_expected.not_to permit(manager, build(:order, shop: shop, status: :paid)) }
  end
end
