class ServiceRequestPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def create?
    user.present? && user.usable?
  end

  def show?
    customer? || provider? || user&.staff?
  end

  # RN-SERV-02: só o prestador visado aceita, recusa, inicia ou conclui.
  def respond?
    provider? || user&.staff?
  end

  # RN-SERV-03: só o cliente cancela, e só enquanto for cancelável.
  def cancel?
    (customer? || user&.staff?) && record.cancellable?
  end

  # Só depois de o prestador confirmar (há um `quoted_price`), e nunca para
  # uma solicitação recusada ou cancelada.
  def pay?
    (customer? || user&.staff?) && payable_state? && payment_retryable?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.all if user&.staff?

      provider_profile_id = user&.service_provider_profile&.id
      scope.where(customer_id: user&.id).or(scope.where(service_provider_profile_id: provider_profile_id))
    end
  end

  private

  def customer?
    user.present? && record.customer_id == user.id
  end

  def provider?
    user.present? && record.service_provider_profile.user_id == user.id
  end

  def payable_state?
    !record.pending? && !record.rejected? && !record.cancelled?
  end

  def payment_retryable?
    record.payment.blank? || record.payment.retryable?
  end
end
