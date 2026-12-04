class DashboardController < ApplicationController
  def show
    authorize :dashboard

    @products_count = policy_scope(Product).count
    @low_stock = policy_scope(Product).where(stock: ..3).order(:stock).limit(5)
    @recent_orders = policy_scope(Order).order(id: :desc).limit(5)
    @pending_count = policy_scope(Order).pending.count
    @revenue_cents = policy_scope(Order).paid.sum(:total_cents) if policy(:dashboard).view_revenue?
  end
end
