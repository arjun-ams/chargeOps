class CreateSites < ActiveRecord::Migration[8.1]
  def change
    create_table :sites do |t|
      t.string :name, null: false
      t.text :address, null: false
      t.integer :power_limit_w
      t.timestamps
    end
    add_index :sites, "lower(name)", unique: true, name: "index_sites_on_lower_name"
    add_check_constraint :sites, "power_limit_w > 0", name: "sites_power_limit_check"
  end
end
