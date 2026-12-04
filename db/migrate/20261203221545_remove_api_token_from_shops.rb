class RemoveApiTokenFromShops < ActiveRecord::Migration[8.1]
  def change
    remove_index :shops, :api_token, unique: true
    remove_column :shops, :api_token, :string, null: false
  end
end
