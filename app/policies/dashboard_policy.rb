class DashboardPolicy < ApplicationPolicy
  def show?
    user&.staff?
  end
end
