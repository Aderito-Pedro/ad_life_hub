class PaymentPolicy < ApplicationPolicy
  def show?
    owner? || user&.staff?
  end

  def refund?
    user&.staff? && record.refundable?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user.staff? ? scope.all : scope.joins(:order).where(orders: { user_id: user.id })
    end
  end

  private

  def owner?
    user.present? && record.order.user_id == user.id
  end
end
