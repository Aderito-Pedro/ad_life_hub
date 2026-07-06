module Api
  module V1
    class MarketplaceController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: [ :categories, :products, :product ]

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
          products: products.map { |product| product_payload(product) },
          meta: pagy_metadata(pagy)
        }, status: :ok
      end

      def product
        product = Product.published.find(params[:id])
        authorize product, :show?

        render json: { product: product_payload(product) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Produto não encontrado" }, status: :not_found
      end

      def favorites_index
        favorites = current_user.favorites.includes(:product).order(created_at: :desc)
        render json: { favorites: favorites.map { |favorite| favorite_payload(favorite) } }, status: :ok
      end

      def favorites
        favorite = current_user.favorites.create!(product_id: params[:product_id])
        render json: { favorite: favorite_payload(favorite) }, status: :created
      rescue ActiveRecord::RecordInvalid
        render json: { error: "Este produto já foi adicionado aos favoritos" }, status: :unprocessable_entity
      end

      def destroy_favorite
        favorite = current_user.favorites.find(params[:id])
        favorite.destroy!
        head :no_content
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Favorito não encontrado" }, status: :not_found
      end

      def cart_items_index
        items = current_user.cart_items.includes(:product).order(created_at: :desc)
        render json: { items: items.map { |item| cart_item_payload(item) } }, status: :ok
      end

      def cart_items
        item = current_user.cart_items.find_or_initialize_by(product_id: params[:product_id])
        item.quantity = params[:quantity].presence&.to_i || item.quantity.to_i + 1
        item.save!
        render json: { item: cart_item_payload(item) }, status: :created
      rescue ActiveRecord::RecordInvalid
        render json: { error: "Não foi possível adicionar o item ao carrinho" }, status: :unprocessable_entity
      end

      def update_cart_item
        item = current_user.cart_items.find(params[:id])
        item.update!(quantity: params[:quantity])
        render json: { item: cart_item_payload(item) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Item do carrinho não encontrado" }, status: :not_found
      rescue ActiveRecord::RecordInvalid
        render json: { error: "Quantidade inválida" }, status: :unprocessable_entity
      end

      def destroy_cart_item
        item = current_user.cart_items.find(params[:id])
        item.destroy!
        head :no_content
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Item do carrinho não encontrado" }, status: :not_found
      end

      private

      def product_payload(product)
        {
          id: product.id,
          name: product.name,
          slug: product.slug,
          description: product.description,
          price: product.price,
          category_id: product.category_id,
          stock_quantity: product.stock_quantity,
          image_url: image_url_for(product)
        }
      end

      def favorite_payload(favorite)
        {
          id: favorite.id,
          user_id: favorite.user_id,
          product_id: favorite.product_id,
          product: product_summary(favorite.product)
        }
      end

      def cart_item_payload(item)
        {
          id: item.id,
          user_id: item.user_id,
          product_id: item.product_id,
          quantity: item.quantity,
          product: product_summary(item.product)
        }
      end

      def product_summary(product)
        {
          name: product.name,
          price: product.price,
          stock_quantity: product.stock_quantity,
          image_url: image_url_for(product)
        }
      end

      def image_url_for(product)
        return nil unless product.image.attached?

        url_for(product.image)
      end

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
