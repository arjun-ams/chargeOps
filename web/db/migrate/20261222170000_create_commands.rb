class CreateCommands < ActiveRecord::Migration[8.1]
  def change
    create_table :commands do |t|
      t.references :charger, null: false, foreign_key: true, index: false
      t.references :connector, foreign_key: true
      t.references :charging_session, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.string :source, null: false, default: "console"
      t.string :kind, null: false
      t.jsonb :payload, null: false, default: {}
      t.uuid :message_id, null: false
      t.string :status, null: false, default: "sending"
      t.string :charger_answer
      t.datetime :expires_at, null: false
      t.datetime :answered_at
      t.timestamps
      t.check_constraint "source IN ('console', 'ai')", name: "commands_source_check"
      t.check_constraint "kind IN ('remote_start', 'remote_stop', 'reset', 'unlock_connector')", name: "commands_kind_check"
      t.check_constraint "status IN ('sending', 'accepted', 'rejected', 'timed_out')", name: "commands_status_check"
    end
    add_index :commands, :message_id, unique: true
    add_index :commands, [ :charger_id, :created_at ]
  end
end
