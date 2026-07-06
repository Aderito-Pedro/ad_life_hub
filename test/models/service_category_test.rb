require "test_helper"

class ServiceCategoryTest < ActiveSupport::TestCase
  test "generates a slug from the name when missing" do
    category = ServiceCategory.create!(name: "Eletricista")
    assert_equal "eletricista", category.slug
  end

  test "defaults active to true" do
    category = ServiceCategory.create!(name: "Canalizador")
    assert category.active
  end

  test "invalid with a duplicate name" do
    ServiceCategory.create!(name: "Pedreiro")
    duplicate = ServiceCategory.new(name: "Pedreiro")

    assert_not duplicate.valid?
  end

  test "active scope only returns active categories" do
    active = ServiceCategory.create!(name: "Advogado", active: true)
    inactive = ServiceCategory.create!(name: "Professor", active: false)

    assert_includes ServiceCategory.active, active
    assert_not_includes ServiceCategory.active, inactive
  end
end
