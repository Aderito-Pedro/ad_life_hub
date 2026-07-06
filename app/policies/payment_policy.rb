class PaymentPolicy < ApplicationPolicy
  def show?
    owner? || user&.staff?
  end

  def refund?
    user&.staff? && record.refundable?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.all if user&.staff?

      scope
        .where(payable_type: "Order", payable_id: Order.where(user_id: user.id).select(:id))
        .or(
          scope.where(
            payable_type: "ServiceRequest",
            payable_id: ServiceRequest.where(customer_id: user.id).select(:id)
          )
        )
    end
  end

  private

  def owner?
    user.present? && record.payable.billing_user_id == user.id
  end
end
