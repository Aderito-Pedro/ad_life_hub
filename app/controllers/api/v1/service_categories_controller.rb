module Api
  module V1
    class ServiceCategoriesController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: [ :index ]

      def index
        authorize ServiceCategory, :index?
        categories = ServiceCategory.active.order(:name)

        render json: { categories: categories.as_json(only: %i[id name slug icon]) }, status: :ok
      end
    end
  end
end
