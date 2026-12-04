class OrderPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    same_shop?
  end

  def create?
    true
  end

  def cancel?
    same_shop? && record.pending? && user.can_manage_catalog?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      own_shop
    end
  end
end
