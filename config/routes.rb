Rails.application.routes.draw do
  resource :session
  resources :passwords, param: :token
  resource :registration, only: [ :new, :create ]
  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"

  resource :profile, only: [ :edit, :update ]
  resource :shop, only: [ :edit, :update ]
  resources :users, except: :show
  resources :products
  resources :orders, only: [ :index, :show, :new, :create ] do
    post :cancel, on: :member
  end

  scope "store/:shop_slug", module: :storefront, as: :storefront do
    root "products#index"
    resources :products, only: :show
    resource :cart, only: :show
    resources :cart_items, only: [ :create, :update, :destroy ], param: :product_id
    resource :checkout, only: [ :new, :create ] do
      get :success
      get :cancel
    end
  end

  namespace :webhooks do
    resource :stripe, only: :create, controller: :stripe
  end
end
