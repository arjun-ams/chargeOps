class CreateAuditLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_logs do |t|
      t.references :user, foreign_key: true
      t.string :source, null: false
      t.string :action, null: false
      t.string :subject_type
      t.bigint :subject_id
      t.jsonb :details, null: false, default: {}
      t.timestamps
    end
    add_index :audit_logs, [ :subject_type, :subject_id ]
    add_index :audit_logs, :created_at
    add_check_constraint :audit_logs, "source IN ('console', 'ai', 'system')", name: "audit_logs_source_check"
  end
end
