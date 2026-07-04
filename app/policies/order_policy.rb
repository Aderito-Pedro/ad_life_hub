class OrderPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def create?
    user.present? && user.usable?
  end

  def show?
    owner? || user&.staff?
  end

  def pay?
    (owner? || user&.staff?) && !record.cancelled? && payment_retryable?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user.staff? ? scope.all : scope.where(user_id: user.id)
    end
  end

  private

  def owner?
    user.present? && record.user_id == user.id
  end

  # Um pagamento novo só pode ser iniciado se ainda não existir, ou se a
  # última tentativa não estiver aprovada/reembolsada (RN04/RN08).
  def payment_retryable?
    record.payment.blank? || record.payment.retryable?
  end
end
