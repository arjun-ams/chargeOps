class CreateChargers < ActiveRecord::Migration[8.1]
  def change
    create_table :chargers do |t|
      t.references :site, null: false, foreign_key: true
      t.string :identity, null: false
      t.string :password_digest, null: false
      t.integer :max_power_w, null: false
      t.string :vendor
      t.string :model
      t.string :serial_number
      t.string :firmware_version
      t.boolean :online, null: false, default: false
      t.uuid :connection_id
      t.datetime :last_seen_at
      t.string :status, null: false, default: "Unavailable"
      t.string :error_code
      t.timestamps
    end
    add_index :chargers, :identity, unique: true
    add_check_constraint :chargers, "max_power_w > 0", name: "chargers_max_power_check"
    add_check_constraint :chargers, "status IN ('Available', 'Preparing', 'Charging', 'SuspendedEVSE', 'SuspendedEV', 'Finishing', 'Reserved', 'Unavailable', 'Faulted')", name: "chargers_status_check"
  end
end
