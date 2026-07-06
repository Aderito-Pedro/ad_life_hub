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
      get "products/:id", to: "marketplace#product", as: :product

      get "favorites", to: "marketplace#favorites_index"
      post "favorites", to: "marketplace#favorites"
      delete "favorites/:id", to: "marketplace#destroy_favorite", as: :favorite

      get "cart_items", to: "marketplace#cart_items_index"
      post "cart_items", to: "marketplace#cart_items"
      patch "cart_items/:id", to: "marketplace#update_cart_item", as: :cart_item
      delete "cart_items/:id", to: "marketplace#destroy_cart_item"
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

      get "service_categories", to: "service_categories#index"

      # `as:` explícito: sem isto, este nome de rota colide com o helper
      # `service_provider_profile` gerado automaticamente para o membro
      # `show`/`update` do recurso plural abaixo — e o Rails, ao colidir,
      # sobrepõe o helper silenciosamente em vez de avisar (foi apanhado só
      # pelos testes: o pedido acabava sempre a bater na acção errada).
      get "service_provider_profile", to: "service_provider_profiles#me", as: :my_service_provider_profile
      resources :service_provider_profiles, only: [ :index, :show, :create, :update ] do
        resources :reviews, only: [ :index ], controller: "reviews"
      end

      resources :service_requests, only: [ :index, :show, :create ] do
        member do
          post "confirm"
          post "reject"
          post "start"
          post "complete"
          post "cancel"
        end
        resource :payment, only: [ :create, :show ], controller: "payments"
        resource :review, only: [ :create ], controller: "reviews"
      end

      namespace :admin do
        get "dashboard", to: "dashboard#show"
        resources :users, only: [ :index, :show, :update ]
        resources :categories, only: [ :index, :show, :create, :update ]
        resources :products, only: [ :index, :show, :create, :update ]
        resources :service_provider_profiles, only: [ :index, :update ]
      end
    end
  end
end
