class ShopPolicy < ApplicationPolicy
  def update?
    record == user.shop && user.admin?
  end
end
