module Api
  module V1
    module Admin
      class ServiceProviderProfilesController < ApplicationController
        include Authenticable

        def index
          authorize ServiceProviderProfile, :moderate?
          profiles = ServiceProviderProfile.where(status: params[:status].presence || "pending_review")
            .order(created_at: :asc)
          pagy, profiles = pagy(profiles)

          render json: { providers: profiles.map { |profile| profile_payload(profile) }, meta: pagy_metadata(pagy) }, status: :ok
        end

        def update
          profile = ServiceProviderProfile.find(params[:id])
          authorize profile, :moderate?

          case params[:status]
          when "approved" then profile.approve!
          when "rejected" then profile.reject!
          else return render(json: { error: "Estado inválido" }, status: :unprocessable_entity)
          end

          Audit::RecordEvent.call(
            action: "admin.service_provider_#{params[:status]}",
            user: current_user,
            auditable: profile,
            request: request
          )
          render json: { provider: profile_payload(profile.reload) }, status: :ok
        end

        private

        def profile_payload(profile)
          {
            id: profile.id,
            user_id: profile.user_id,
            full_name: profile.user.full_name,
            email: profile.user.email,
            city: profile.city,
            bio: profile.bio,
            base_price: profile.base_price,
            status: profile.status,
            categories: profile.service_categories.pluck(:name)
          }
        end
      end
    end
  end
end
