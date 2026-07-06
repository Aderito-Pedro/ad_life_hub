module Api
  module V1
    class ServiceProviderProfilesController < ApplicationController
      include Authenticable

      skip_before_action :authenticate_request, only: %i[index show]

      def index
        profiles = policy_scope(ServiceProviderProfile).includes(:service_categories, :user)
        if params[:category_id].present?
          profiles = profiles.joins(:service_provider_categories)
            .where(service_provider_categories: { service_category_id: params[:category_id] })
        end
        pagy, profiles = pagy(profiles.distinct)

        render json: {
          providers: profiles.map { |profile| provider_payload(profile) },
          meta: pagy_metadata(pagy)
        }, status: :ok
      end

      def show
        profile = ServiceProviderProfile.find(params[:id])
        authorize profile

        render json: { provider: provider_payload(profile, detailed: true) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Prestador não encontrado" }, status: :not_found
      end

      # GET /service_provider_profile — a candidatura/perfil do próprio utilizador.
      def me
        profile = current_user.service_provider_profile
        return render(json: { error: "Ainda não tem uma candidatura a prestador" }, status: :not_found) unless profile

        render json: { provider: provider_payload(profile, detailed: true) }, status: :ok
      end

      def create
        authorize ServiceProviderProfile, :create?
        if current_user.service_provider_profile.present?
          return render(json: { error: "Já tem uma candidatura a prestador" }, status: :unprocessable_entity)
        end

        profile = current_user.build_service_provider_profile(profile_params)
        profile.save!
        assign_categories(profile)

        Audit::RecordEvent.call(action: "service_provider.applied", user: current_user, auditable: profile, request: request)
        render json: { provider: provider_payload(profile.reload, detailed: true) }, status: :created
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      def update
        profile = ServiceProviderProfile.find(params[:id])
        authorize profile

        profile.update!(profile_params)
        assign_categories(profile)

        render json: { provider: provider_payload(profile.reload, detailed: true) }, status: :ok
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      private

      def profile_params
        params.require(:service_provider_profile).permit(:bio, :city, :base_price)
      end

      def assign_categories(profile)
        ids = params.dig(:service_provider_profile, :service_category_ids)
        return if ids.blank?

        profile.service_category_ids = ids
      end

      def provider_payload(profile, detailed: false)
        payload = {
          id: profile.id,
          full_name: profile.user.full_name,
          city: profile.city,
          base_price: profile.base_price,
          average_rating: profile.average_rating,
          reviews_count: profile.reviews_count,
          categories: profile.service_categories.as_json(only: %i[id name slug])
        }

        if detailed
          payload[:bio] = profile.bio
          payload[:status] = profile.status
        end

        payload
      end
    end
  end
end
