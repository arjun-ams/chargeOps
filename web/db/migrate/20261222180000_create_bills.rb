class CreateBills < ActiveRecord::Migration[8.1]
  def change
    create_table :bills do |t|
      t.references :charging_session, null: false, foreign_key: true, index: { unique: true }
      t.references :customer, null: false, foreign_key: true
      t.bigint :energy_wh, null: false
      t.integer :rate_paise_per_kwh, null: false
      t.integer :energy_paise, null: false
      t.integer :fee_paise, null: false
      t.integer :total_paise, null: false
      t.timestamps
      t.check_constraint "total_paise = energy_paise + fee_paise", name: "bills_total_check"
      t.check_constraint "energy_wh >= 0 AND energy_paise >= 0 AND fee_paise >= 0", name: "bills_not_negative_check"
    end
  end
end
