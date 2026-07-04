Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      post "register", to: "authentication#register"
      post "login", to: "authentication#login"
      get "me", to: "users#me"
      patch "profile", to: "users#update"
      put "password", to: "users#change_password"

      get "categories", to: "marketplace#categories"
      get "products", to: "marketplace#products"
      post "favorites", to: "marketplace#favorites"
      post "cart_items", to: "marketplace#cart_items"
      post "orders", to: "orders#create"
      post "orders/:order_id/payments", to: "payments#create", as: :order_payments
    end
  end
end
