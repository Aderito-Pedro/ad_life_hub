module Orders
  class CreateFromCart
    DEFAULT_DELIVERY_FEE = 1500

    class EmptyCartError < StandardError; end

    class InsufficientStockError < StandardError
      attr_reader :product

      def initialize(product)
        @product = product
        super("Stock insuficiente para o produto '#{product.name}'")
      end
    end

    def initialize(user:, delivery_address: nil)
      @user = user
      @delivery_address = delivery_address
    end

    def call
      ActiveRecord::Base.transaction do
        cart_items = @user.cart_items.lock.to_a
        raise EmptyCartError if cart_items.empty?

        products_by_id = Product.lock.where(id: cart_items.map(&:product_id)).index_by(&:id)
        validate_stock!(cart_items, products_by_id)

        order = build_order(cart_items, products_by_id)
        create_order_items!(order, cart_items, products_by_id)
        decrement_stock!(cart_items, products_by_id)

        order.create_delivery!(status: "pending", tracking_code: "DLV-#{order.id.to_s.rjust(6, '0')}")
        @user.cart_items.where(id: cart_items.map(&:id)).delete_all

        order
      end
    end

    private

    def validate_stock!(cart_items, products_by_id)
      cart_items.each do |item|
        product = products_by_id.fetch(item.product_id)
        raise InsufficientStockError, product if product.stock_quantity < item.quantity
      end
    end

    def build_order(cart_items, products_by_id)
      total_amount = cart_items.sum { |item| item.quantity * products_by_id.fetch(item.product_id).price }

      @user.orders.create!(
        delivery_address: @delivery_address.presence || "Endereço não informado",
        delivery_fee: DEFAULT_DELIVERY_FEE,
        total_amount: total_amount
      )
    end

    def create_order_items!(order, cart_items, products_by_id)
      cart_items.each do |item|
        product = products_by_id.fetch(item.product_id)
        order.order_items.create!(
          product: product,
          quantity: item.quantity,
          unit_price: product.price,
          subtotal: item.quantity * product.price
        )
      end
    end

    def decrement_stock!(cart_items, products_by_id)
      cart_items.each do |item|
        products_by_id.fetch(item.product_id).decrement!(:stock_quantity, item.quantity)
      end
    end
  end
end
