class CategoryPolicy < ApplicationPolicy
  def index?
    true
  end

  def manage?
    user&.staff?
  end
end
