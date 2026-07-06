module Api
  module V1
    class ReviewsController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: [ :index ]

      # GET /service_provider_profiles/:service_provider_profile_id/reviews — público
      def index
        profile = ServiceProviderProfile.visible.find(params[:service_provider_profile_id])
        reviews = profile.reviews.includes(:user).order(created_at: :desc)
        pagy, reviews = pagy(reviews)

        render json: { reviews: reviews.map { |review| review_payload(review) }, meta: pagy_metadata(pagy) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Prestador não encontrado" }, status: :not_found
      end

      # POST /service_requests/:service_request_id/review — RN-SERV-04: só o
      # cliente da solicitação, só depois de completed, uma única vez.
      def create
        service_request = current_user.service_requests.find(params[:service_request_id])

        unless service_request.completed?
          return render(json: { error: "Só pode avaliar depois de o serviço estar concluído" }, status: :unprocessable_entity)
        end

        review = current_user.reviews.create!(
          reviewable: service_request,
          rating: params[:rating],
          comment: params[:comment]
        )

        Audit::RecordEvent.call(action: "review.created", user: current_user, auditable: review, request: request)
        render json: { review: review_payload(review) }, status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Solicitação não encontrada" }, status: :not_found
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      private

      def review_payload(review)
        {
          id: review.id,
          rating: review.rating,
          comment: review.comment,
          author: review.user.full_name,
          created_at: review.created_at
        }
      end
    end
  end
end
