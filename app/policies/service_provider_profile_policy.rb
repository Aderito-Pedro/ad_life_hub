class ServiceProviderProfilePolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    record.approved? || owner? || user&.staff?
  end

  def create?
    user.present?
  end

  def update?
    owner? || user&.staff?
  end

  # Aprovar/recusar uma candidatura a prestador — RN-SERV: só staff.
  def moderate?
    user&.staff?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user&.staff? ? scope.all : scope.visible
    end
  end

  private

  def owner?
    user.present? && record.user_id == user.id
  end
end
