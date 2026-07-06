require "test_helper"

class ServiceCategoriesControllerTest < ActionDispatch::IntegrationTest
  test "index returns active categories without authentication" do
    category = ServiceCategory.create!(name: "Eletricista")

    get api_v1_service_categories_url

    assert_response :ok
    assert_includes JSON.parse(response.body)["categories"].map { |c| c["name"] }, category.name
  end

  test "index excludes inactive categories" do
    ServiceCategory.create!(name: "Canalizador", active: false)

    get api_v1_service_categories_url

    assert_response :ok
    assert_not_includes JSON.parse(response.body)["categories"].map { |c| c["name"] }, "Canalizador"
  end
end
