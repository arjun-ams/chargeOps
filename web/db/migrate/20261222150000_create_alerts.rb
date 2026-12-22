class CreateAlerts < ActiveRecord::Migration[8.1]
  def change
    create_table :alerts do |t|
      t.references :charger, foreign_key: true
      t.references :connector, foreign_key: true
      t.references :charging_session, foreign_key: true
      t.string :kind, null: false
      t.string :error_code
      t.datetime :opened_at, null: false
      t.datetime :notified_at
      t.datetime :acknowledged_at
      t.references :acknowledged_by, foreign_key: { to_table: :users }
      t.datetime :resolved_at
      t.timestamps
      t.check_constraint "kind IN ('offline', 'fault', 'stuck_session', 'consumer_behind')", name: "alerts_kind_check"
    end
    # One open alert per problem. Empty columns count as equal, so the rule holds for them too.
    add_index :alerts, [ :charger_id, :connector_id, :kind ], unique: true, nulls_not_distinct: true,
      where: "resolved_at IS NULL", name: "index_alerts_one_open"
    add_index :alerts, :opened_at

    add_column :users, :alerts_seen_at, :datetime
  end
end
