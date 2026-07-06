class ProductPolicy < ApplicationPolicy
  def index?
    true
  end

  def show?
    true
  end

  def manage?
    user&.staff?
  end
end
