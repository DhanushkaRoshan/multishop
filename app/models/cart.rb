class Cart
  Line = Struct.new(:product, :quantity) do
    def subtotal_cents
      product.price_cents * quantity
    end
  end

  def initialize(session, shop)
    @session = session
    @shop = shop
  end

  def lines
    @lines ||= begin
      products = @shop.products.where(id: items.keys).index_by { |product| product.id.to_s }
      items.filter_map { |id, quantity| Line.new(products[id], quantity) if products[id] }
    end
  end

  def add(product, quantity = 1)
    update(product, items.fetch(product.id.to_s, 0) + quantity.to_i)
  end

  def update(product, quantity)
    quantity = [ quantity.to_i, product.stock ].min
    quantity.positive? ? save(items.merge(product.id.to_s => quantity)) : remove(product)
  end

  def remove(product)
    save(items.except(product.id.to_s))
  end

  def clear
    save({})
  end

  def count
    lines.sum(&:quantity)
  end

  def empty?
    lines.empty?
  end

  def total_cents
    lines.sum(&:subtotal_cents)
  end

  def to_order_items
    lines.map { |line| { product_id: line.product.id, quantity: line.quantity } }
  end

  private

  def items
    (@session[:carts] || {}).fetch(@shop.id.to_s, {})
  end

  def save(new_items)
    @session[:carts] = (@session[:carts] || {}).merge(@shop.id.to_s => new_items)
    @lines = nil
  end
end
