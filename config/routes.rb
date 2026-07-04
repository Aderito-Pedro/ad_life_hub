Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      post "register", to: "authentication#register"
      post "login", to: "authentication#login"
      post "refresh", to: "authentication#refresh"
      delete "logout", to: "authentication#logout"

      resources :sessions, only: [ :index, :destroy ]

      get "me", to: "users#me"
      patch "profile", to: "users#update"
      put "password", to: "users#change_password"

      get "categories", to: "marketplace#categories"
      get "products", to: "marketplace#products"
      post "favorites", to: "marketplace#favorites"
      post "cart_items", to: "marketplace#cart_items"
      resources :orders, only: [ :index, :show, :create ] do
        resource :payment, only: [ :create, :show ], controller: "payments"
      end

      resources :payments, only: [] do
        member do
          post "refund"
        end
      end

      namespace :webhooks do
        post "payments/:provider", to: "payments#create"
      end

      resources :audit_logs, only: [ :index ]
    end
  end
end
