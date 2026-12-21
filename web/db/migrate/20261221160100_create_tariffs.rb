class CreateTariffs < ActiveRecord::Migration[8.1]
  def change
    create_table :tariffs do |t|
      t.references :site, null: false, foreign_key: true, index: { unique: true }
      t.integer :rate_paise_per_kwh, null: false
      t.integer :session_fee_paise, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :tariffs, "rate_paise_per_kwh > 0", name: "tariffs_rate_check"
    add_check_constraint :tariffs, "session_fee_paise >= 0", name: "tariffs_fee_check"
  end
end
