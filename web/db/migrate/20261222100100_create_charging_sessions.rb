class CreateChargingSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :charging_sessions do |t|
      t.references :connector, null: false, foreign_key: true, index: false
      t.references :customer, foreign_key: true
      t.string :id_tag_code, null: false
      t.string :status, null: false, default: "active"
      t.datetime :started_at, null: false
      t.datetime :ended_at
      t.bigint :start_wh, null: false
      t.bigint :latest_wh, null: false
      t.bigint :end_wh
      t.datetime :energy_increased_at, null: false
      t.integer :rate_paise_per_kwh, null: false
      t.integer :session_fee_paise, null: false
      t.string :stop_reason
      t.string :review_reason
      t.timestamps
    end
    add_index :charging_sessions, [ :connector_id, :id_tag_code, :started_at ], unique: true, name: "index_charging_sessions_on_start"
    add_index :charging_sessions, :connector_id, unique: true, where: "status = 'active'", name: "index_charging_sessions_one_active"
    add_index :charging_sessions, [ :connector_id, :started_at ]
    add_check_constraint :charging_sessions, "status IN ('active', 'completed', 'rejected')", name: "charging_sessions_status_check"
  end
end
