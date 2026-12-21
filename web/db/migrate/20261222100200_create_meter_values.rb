class CreateMeterValues < ActiveRecord::Migration[8.1]
  def change
    create_table :meter_values do |t|
      t.references :charging_session, null: false, foreign_key: true, index: false
      t.datetime :measured_at, null: false
      t.bigint :energy_wh, null: false
      t.integer :power_w
      t.timestamps
    end
    add_index :meter_values, [ :charging_session_id, :measured_at ], unique: true
    add_index :meter_values, :measured_at
  end
end
