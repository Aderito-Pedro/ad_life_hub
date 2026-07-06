require "test_helper"

class ProductTest < ActiveSupport::TestCase
  def valid_attributes
    { name: "Cadeira de Escritório", price: 45_000, stock_quantity: 5, category: categories(:one) }
  end

  test "valid with all required attributes" do
    assert Product.new(valid_attributes).valid?
  end

  test "generates a slug from the name when missing" do
    product = Product.create!(valid_attributes)
    assert_equal "cadeira-de-escritorio", product.slug
  end

  test "defaults active to true and published to false until explicitly published" do
    product = Product.create!(valid_attributes)
    assert_not product.published
    assert product.active
  end

  test "invalid with a negative price" do
    product = Product.new(valid_attributes.merge(price: -1))
    assert_not product.valid?
    assert_includes product.errors.attribute_names, :price
  end

  test "invalid with a negative stock_quantity" do
    product = Product.new(valid_attributes.merge(stock_quantity: -1))
    assert_not product.valid?
    assert_includes product.errors.attribute_names, :stock_quantity
  end

  test "published scope only returns published and active products" do
    published = Product.create!(valid_attributes.merge(name: "Produto Publicado", published: true))
    unpublished = Product.create!(valid_attributes.merge(name: "Produto Rascunho"))

    assert_includes Product.published, published
    assert_not_includes Product.published, unpublished
  end

  test "by_category scope filters by category_id when present" do
    other_category = Category.create!(name: "Outra Categoria")
    other_product = Product.create!(valid_attributes.merge(name: "Produto Outro", category: other_category))
    same_category_product = Product.create!(valid_attributes.merge(name: "Produto Mesmo"))

    scoped = Product.by_category(categories(:one).id)

    assert_includes scoped, same_category_product
    assert_not_includes scoped, other_product
  end

  test "accepts an attached image of an allowed content type" do
    product = Product.new(valid_attributes)
    product.image.attach(io: File.open(Rails.root.join("test/fixtures/files/test_product_image.png")), filename: "product.png", content_type: "image/png")

    assert product.valid?
  end

  test "rejects an attached image with a disallowed content type" do
    product = Product.new(valid_attributes)
    product.image.attach(io: File.open(Rails.root.join("test/fixtures/files/test_invalid_file.txt")), filename: "product.txt", content_type: "text/plain")

    assert_not product.valid?
    assert_includes product.errors.attribute_names, :image
  end
end
