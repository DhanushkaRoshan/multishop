class AddSlugToShops < ActiveRecord::Migration[8.1]
  class MigrationShop < ActiveRecord::Base
    self.table_name = "shops"
  end

  def up
    add_column :shops, :slug, :string

    MigrationShop.find_each do |shop|
      shop.update_columns(slug: "#{shop.name.parameterize}-#{shop.id}")
    end

    change_column_null :shops, :slug, false
    add_index :shops, :slug, unique: true
  end

  def down
    remove_column :shops, :slug
  end
end
