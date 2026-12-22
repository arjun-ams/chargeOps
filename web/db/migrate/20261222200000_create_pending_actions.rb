class CreatePendingActions < ActiveRecord::Migration[8.1]
  def change
    create_table :pending_actions do |t|
      t.references :charger, null: false, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.string :kind, null: false, default: "reset"
      t.jsonb :payload, null: false, default: {}
      t.text :reason, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :expires_at, null: false
      t.references :approved_by, foreign_key: { to_table: :users }
      t.datetime :approved_at
      t.references :command, foreign_key: true, index: { unique: true }
      t.timestamps
      t.check_constraint "kind IN ('reset')", name: "pending_actions_kind_check"
      t.check_constraint "status IN ('pending', 'approved', 'declined', 'expired')", name: "pending_actions_status_check"
    end
  end
end
