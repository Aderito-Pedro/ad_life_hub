module Api
  module V1
    module Admin
      class ProductsController < ApplicationController
        include Authenticable

        def index
          authorize Product, :manage?
          products = Product.order(created_at: :desc)
          products = products.where(category_id: params[:category_id]) if params[:category_id].present?
          products = products.where("name ILIKE :q", q: "%#{params[:q]}%") if params[:q].present?
          pagy, products = pagy(products)

          render json: { products: products.map { |product| product_payload(product) }, meta: pagy_metadata(pagy) }, status: :ok
        end

        def show
          product = Product.find(params[:id])
          authorize product, :manage?

          render json: { product: product_payload(product) }, status: :ok
        end

        def create
          authorize Product, :manage?
          product = Product.new(product_params)
          product.save!

          Audit::RecordEvent.call(action: "admin.product_created", user: current_user, auditable: product, request: request)
          render json: { product: product_payload(product) }, status: :created
        end

        def update
          product = Product.find(params[:id])
          authorize product, :manage?
          product.update!(product_params)

          Audit::RecordEvent.call(action: "admin.product_updated", user: current_user, auditable: product, metadata: { changes: product.previous_changes }, request: request)
          render json: { product: product_payload(product) }, status: :ok
        end

        private

        def product_params
          params.require(:product).permit(:name, :slug, :description, :price, :category_id, :stock_quantity, :published, :active, :image)
        end

        def product_payload(product)
          {
            id: product.id,
            name: product.name,
            slug: product.slug,
            description: product.description,
            price: product.price,
            category_id: product.category_id,
            stock_quantity: product.stock_quantity,
            published: product.published,
            active: product.active,
            image_url: product.image.attached? ? url_for(product.image) : nil
          }
        end
      end
    end
  end
end
