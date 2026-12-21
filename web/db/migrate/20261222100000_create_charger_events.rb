class CreateChargerEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :charger_events do |t|
      t.references :charger, null: false, foreign_key: true, index: false
      t.references :connector, foreign_key: true
      t.string :kind, null: false
      t.string :status
      t.string :error_code
      t.string :vendor_error_code
      t.datetime :occurred_at, null: false
      t.timestamps
    end
    add_index :charger_events, [ :charger_id, :occurred_at ]
    add_check_constraint :charger_events, "kind IN ('boot', 'online', 'offline', 'status')", name: "charger_events_kind_check"
    add_check_constraint :charger_events, "status IN ('Available', 'Preparing', 'Charging', 'SuspendedEVSE', 'SuspendedEV', 'Finishing', 'Reserved', 'Unavailable', 'Faulted')", name: "charger_events_status_check"
  end
end
