require "rails_helper"

RSpec.describe UserPolicy do
  subject { described_class }

  let(:shop) { create(:shop) }
  let(:admin) { create(:user, :admin, shop: shop) }
  let(:member) { create(:user, shop: shop) }

  permissions :index?, :create? do
    it { is_expected.to permit(admin, User) }
    it { is_expected.not_to permit(create(:user, :manager, shop: shop), User) }
  end

  permissions :update? do
    it { is_expected.to permit(admin, member) }
    it { is_expected.not_to permit(admin, create(:user)) }
  end

  permissions :destroy? do
    it { is_expected.to permit(admin, member) }
    it { is_expected.not_to permit(admin, admin) }
  end
end
