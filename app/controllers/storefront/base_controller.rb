module Storefront
  class BaseController < ApplicationController
    allow_unauthenticated_access
    layout "storefront"

    before_action :set_shop

    helper_method :cart

    private

    def set_shop
      @shop = Shop.find_by!(slug: params[:shop_slug])
    end

    def cart
      @cart ||= Cart.new(session, @shop)
    end
  end
end
