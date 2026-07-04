module Api
  module V1
    class MarketplaceController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: [ :categories, :products ]

      SORTABLE_PRODUCT_COLUMNS = %w[created_at price name].freeze

      def categories
        authorize Category, :index?
        categories = Category.where(active: true).order(:name)
        render json: { categories: categories.as_json(only: %i[id name slug description]) }, status: :ok
      end

      def products
        authorize Product, :index?

        products = Product.published
          .by_category(params[:category_id])
          .then { |scope| search_by_name(scope) }
          .order(sort_column => sort_direction)

        pagy, products = pagy(products)

        render json: {
          products: products.as_json(only: %i[id name slug description price category_id stock_quantity]),
          meta: pagy_metadata(pagy)
        }, status: :ok
      end

      def favorites
        favorite = current_user.favorites.create!(product_id: params[:product_id])
        render json: { favorite: favorite.as_json(only: %i[id user_id product_id]) }, status: :created
      rescue ActiveRecord::RecordInvalid
        render json: { error: "Este produto já foi adicionado aos favoritos" }, status: :unprocessable_entity
      end

      def cart_items
        item = current_user.cart_items.find_or_initialize_by(product_id: params[:product_id])
        item.quantity = params[:quantity].presence&.to_i || item.quantity.to_i + 1
        item.save!
        render json: { item: item.as_json(only: %i[id user_id product_id quantity]) }, status: :created
      rescue ActiveRecord::RecordInvalid
        render json: { error: "Não foi possível adicionar o item ao carrinho" }, status: :unprocessable_entity
      end

      private

      def search_by_name(scope)
        return scope if params[:q].blank?

        scope.where("products.name ILIKE :q", q: "%#{params[:q]}%")
      end

      def sort_column
        SORTABLE_PRODUCT_COLUMNS.include?(params[:sort]) ? params[:sort] : "created_at"
      end

      def sort_direction
        params[:direction].to_s.downcase == "asc" ? :asc : :desc
      end
    end
  end
end
