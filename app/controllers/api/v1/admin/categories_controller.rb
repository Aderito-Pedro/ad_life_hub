module Api
  module V1
    module Admin
      class CategoriesController < ApplicationController
        include Authenticable

        def index
          authorize Category, :manage?
          categories = Category.order(:name)

          render json: { categories: categories.map { |category| category_payload(category) } }, status: :ok
        end

        def show
          category = Category.find(params[:id])
          authorize category, :manage?

          render json: { category: category_payload(category) }, status: :ok
        end

        def create
          authorize Category, :manage?
          category = Category.new(category_params)
          category.save!

          Audit::RecordEvent.call(action: "admin.category_created", user: current_user, auditable: category, request: request)
          render json: { category: category_payload(category) }, status: :created
        end

        def update
          category = Category.find(params[:id])
          authorize category, :manage?
          category.update!(category_params)

          Audit::RecordEvent.call(action: "admin.category_updated", user: current_user, auditable: category, metadata: { changes: category.previous_changes }, request: request)
          render json: { category: category_payload(category) }, status: :ok
        end

        private

        def category_params
          params.require(:category).permit(:name, :slug, :description, :active)
        end

        def category_payload(category)
          {
            id: category.id,
            name: category.name,
            slug: category.slug,
            description: category.description,
            active: category.active
          }
        end
      end
    end
  end
end
