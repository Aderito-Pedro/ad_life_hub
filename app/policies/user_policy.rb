class UserPolicy < ApplicationPolicy
  def index?
    user&.staff?
  end

  def show?
    user&.staff?
  end

  def update_status?
    user&.staff?
  end

  # RN01/RN03: só admin altera roles, e nunca o seu próprio.
  def update_role?
    user&.admin? && user != record
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      user&.staff? ? scope.all : scope.none
    end
  end
end
