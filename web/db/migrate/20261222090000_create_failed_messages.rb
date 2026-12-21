class CreateFailedMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :failed_messages do |t|
      t.string :stream_entry_id, null: false
      t.string :charger_identity, null: false
      t.string :action, null: false
      t.jsonb :payload, null: false, default: {}
      t.text :error, null: false
      t.datetime :resolved_at
      t.timestamps
    end
    add_index :failed_messages, :stream_entry_id, unique: true
  end
end
