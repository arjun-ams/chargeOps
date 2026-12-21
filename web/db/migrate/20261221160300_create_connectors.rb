class CreateConnectors < ActiveRecord::Migration[8.1]
  def change
    create_table :connectors do |t|
      t.references :charger, null: false, foreign_key: true, index: false
      t.integer :number, null: false
      t.string :status, null: false, default: "Unavailable"
      t.string :error_code
      t.datetime :status_changed_at
      t.timestamps
    end
    add_index :connectors, [ :charger_id, :number ], unique: true
    add_check_constraint :connectors, "number > 0", name: "connectors_number_check"
    add_check_constraint :connectors, "status IN ('Available', 'Preparing', 'Charging', 'SuspendedEVSE', 'SuspendedEV', 'Finishing', 'Reserved', 'Unavailable', 'Faulted')", name: "connectors_status_check"
  end
end
