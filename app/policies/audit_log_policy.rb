class AuditLogPolicy < ApplicationPolicy
  def index?
    user&.staff?
  end
end
