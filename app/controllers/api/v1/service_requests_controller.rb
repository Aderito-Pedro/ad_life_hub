module Api
  module V1
    class ServiceRequestsController < ApplicationController
      include Authenticable

      def index
        requests = policy_scope(ServiceRequest)
          .includes(:service_category, service_provider_profile: :user)
          .order(created_at: :desc)
        pagy, requests = pagy(requests)

        render json: { service_requests: requests.map { |r| request_payload(r) }, meta: pagy_metadata(pagy) }, status: :ok
      end

      def show
        service_request = ServiceRequest.find(params[:id])
        authorize service_request

        render json: { service_request: request_payload(service_request) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Solicitação não encontrada" }, status: :not_found
      end

      def create
        authorize ServiceRequest, :create?
        provider = ServiceProviderProfile.visible.find(params[:service_provider_profile_id])

        service_request = current_user.service_requests.create!(
          service_provider_profile: provider,
          service_category_id: params[:service_category_id],
          description: params[:description],
          address: params[:address],
          scheduled_at: params[:scheduled_at]
        )

        Audit::RecordEvent.call(action: "service_request.created", user: current_user, auditable: service_request, request: request)
        render json: { service_request: request_payload(service_request) }, status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Prestador não encontrado" }, status: :not_found
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      def confirm
        service_request = ServiceRequest.find(params[:id])
        authorize service_request, :respond?
        service_request.confirm!(quoted_price: params[:quoted_price])

        Audit::RecordEvent.call(action: "service_request.confirmed", user: current_user, auditable: service_request, request: request)
        render json: { service_request: request_payload(service_request.reload) }, status: :ok
      rescue ServiceRequest::InvalidTransitionError => e
        render json: { error: e.message }, status: :unprocessable_entity
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      def reject
        service_request = ServiceRequest.find(params[:id])
        authorize service_request, :respond?
        service_request.reject!

        Audit::RecordEvent.call(action: "service_request.rejected", user: current_user, auditable: service_request, request: request)
        render json: { service_request: request_payload(service_request.reload) }, status: :ok
      rescue ServiceRequest::InvalidTransitionError => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      def start
        service_request = ServiceRequest.find(params[:id])
        authorize service_request, :respond?
        service_request.start!

        render json: { service_request: request_payload(service_request.reload) }, status: :ok
      rescue ServiceRequest::InvalidTransitionError => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      def complete
        service_request = ServiceRequest.find(params[:id])
        authorize service_request, :respond?
        service_request.complete!

        Audit::RecordEvent.call(action: "service_request.completed", user: current_user, auditable: service_request, request: request)
        render json: { service_request: request_payload(service_request.reload) }, status: :ok
      rescue ServiceRequest::InvalidTransitionError => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      def cancel
        service_request = ServiceRequest.find(params[:id])
        authorize service_request, :cancel?
        service_request.cancel!

        render json: { service_request: request_payload(service_request.reload) }, status: :ok
      rescue ServiceRequest::InvalidTransitionError => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      private

      def request_payload(service_request)
        {
          id: service_request.id,
          status: service_request.status,
          payment_status: service_request.payment_status,
          description: service_request.description,
          address: service_request.address,
          scheduled_at: service_request.scheduled_at,
          quoted_price: service_request.quoted_price,
          service_category: {
            id: service_request.service_category_id,
            name: service_request.service_category.name
          },
          # `customer.id` e `provider.user_id` (não o id do perfil) são o que
          # a app usa para saber, sem outro pedido, se o utilizador atual é o
          # cliente ou o prestador desta solicitação — e por isso que botões
          # mostrar (confirmar/recusar vs. cancelar/avaliar).
          customer: {
            id: service_request.customer_id,
            full_name: service_request.customer.full_name
          },
          provider: {
            id: service_request.service_provider_profile_id,
            user_id: service_request.service_provider_profile.user_id,
            full_name: service_request.service_provider_profile.user.full_name
          },
          created_at: service_request.created_at
        }
      end
    end
  end
end
