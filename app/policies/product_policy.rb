class ProductPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    same_shop?
  end

  def create?
    user.can_manage_catalog?
  end

  def update?
    same_shop? && user.can_manage_catalog?
  end

  def destroy?
    same_shop? && user.admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      own_shop
    end
  end
end
