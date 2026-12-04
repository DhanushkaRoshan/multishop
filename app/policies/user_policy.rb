class UserPolicy < ApplicationPolicy
  def index?
    user.admin?
  end

  def create?
    user.admin?
  end

  def update?
    same_shop? && user.admin?
  end

  def destroy?
    update? && record != user
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      own_shop
    end
  end
end
