module Api
  module V1
    class MarketplaceController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: [:categories, :products]

      def categories
        categories = Category.where(active: true).order(:name)
        render json: { categories: categories.as_json(only: %i[id name slug description]) }, status: :ok
      end

      def products
        products = Product.published.by_category(params[:category_id]).order(created_at: :desc)
        render json: { products: products.as_json(only: %i[id name slug description price category_id]) }, status: :ok
      end

      def favorites
        favorite = current_user.favorites.create(product_id: params[:product_id])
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
    end
  end
end
