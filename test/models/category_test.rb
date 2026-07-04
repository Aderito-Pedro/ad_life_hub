require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  test "valid with a unique name" do
    assert Category.new(name: "Eletrónica").valid?
  end

  test "invalid with a duplicate name" do
    duplicate = Category.new(name: categories(:one).name)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end

  test "generates a slug from the name when missing" do
    category = Category.create!(name: "Casa e Jardim")
    assert_equal "casa-e-jardim", category.slug
  end

  test "defaults active to true" do
    category = Category.create!(name: "Desporto")
    assert category.active
  end

  test "restricts destruction when it has products" do
    category = categories(:one)
    Product.create!(name: "Produto Associado", price: 10, stock_quantity: 1, category: category)

    assert_not category.destroy
    assert_includes category.errors[:base], "Cannot delete record because dependent products exist"
  end
end
