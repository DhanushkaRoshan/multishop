class DashboardPolicy < ApplicationPolicy
  def show?
    true
  end

  def view_revenue?
    user.can_manage_catalog?
  end
end
