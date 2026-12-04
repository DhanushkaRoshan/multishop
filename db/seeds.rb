demo_shops = {
  "Maple Apparel" => [
    [ "Classic Tee", "TEE-001", 2_500, 20 ],
    [ "Heather Grey Tee", "TEE-002", 2_500, 18 ],
    [ "Navy Tee", "TEE-003", 2_500, 24 ],
    [ "Forest Green Tee", "TEE-004", 2_500, 9 ],
    [ "Rust Tee", "TEE-005", 2_500, 2 ],
    [ "Cream Long Sleeve Tee", "LS-001", 3_200, 14 ],
    [ "Charcoal Long Sleeve Tee", "LS-002", 3_200, 11 ],
    [ "Hoodie", "HOOD-001", 5_500, 5 ],
    [ "Maple Red Hoodie", "HOOD-002", 5_800, 16 ],
    [ "Oatmeal Hoodie", "HOOD-003", 5_800, 7 ],
    [ "Sage Crewneck Sweatshirt", "CREW-001", 4_800, 12 ],
    [ "Black Crewneck Sweatshirt", "CREW-002", 4_800, 0 ],
    [ "Denim Jacket", "JKT-001", 8_900, 6 ],
    [ "Olive Puffer Jacket", "JKT-002", 14_500, 4 ],
    [ "Yellow Rain Jacket", "JKT-003", 9_900, 8 ],
    [ "Khaki Chinos", "PNT-001", 6_200, 15 ],
    [ "Grey Joggers", "PNT-002", 4_500, 21 ],
    [ "Dark Wash Jeans", "PNT-003", 7_500, 13 ],
    [ "Canvas Shorts", "SHT-001", 3_800, 10 ],
    [ "Navy Running Shorts", "SHT-002", 3_200, 3 ],
    [ "Maple Red Cap", "CAP-001", 2_800, 25 ],
    [ "Navy Cap", "CAP-002", 2_800, 19 ],
    [ "Red Pom Beanie", "BEA-001", 2_400, 30 ],
    [ "Grey Pom Beanie", "BEA-002", 2_400, 22 ],
    [ "Plaid Wool Scarf", "SCF-001", 3_900, 9 ],
    [ "Wool Hiking Socks", "SCK-001", 1_800, 40 ],
    [ "Striped Crew Socks", "SCK-002", 1_400, 35 ],
    [ "Canvas Tote Bag", "BAG-001", 2_200, 17 ],
    [ "Wool Mittens", "MIT-001", 2_600, 1 ],
    [ "Plaid Flannel Shirt", "FLN-001", 5_200, 12 ]
  ],
  "Prairie Coffee" => [ [ "Whole Bean 1kg", "BEAN-1KG", 3_200, 12 ], [ "Ceramic Mug", "MUG-001", 1_800, 1 ] ]
}

demo_shops.each do |name, products|
  shop = Shop.find_or_create_by!(name: name)
  domain = "#{name.parameterize}.test"

  image_dir = Rails.root.join("db/seeds/images", name.parameterize)

  products.each do |title, sku, price_cents, stock|
    product = shop.products.find_or_create_by!(sku: sku) do |new_product|
      new_product.title = title
      new_product.price_cents = price_cents
      new_product.stock = stock
    end

    image_path = image_dir.join("#{sku.downcase}.png")
    if image_path.exist? && !product.image.attached?
      product.image.attach(io: image_path.open, filename: image_path.basename.to_s, content_type: "image/png")
    end
  end

  puts "#{name}  store: http://localhost:3000/store/#{shop.slug}"
  User.roles.each_key do |role|
    shop.users.find_or_create_by!(email_address: "#{role}@#{domain}") do |user|
      user.name = "#{role.capitalize} User"
      user.role = role
      user.password = "password123"
    end
    puts "  #{role}@#{domain} / password123"
  end
end
