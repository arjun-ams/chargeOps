class AddReviewToChargingSessions < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_column :charging_sessions, :reviewed_at, :datetime
    add_reference :charging_sessions, :reviewed_by, index: { algorithm: :concurrently }
    add_foreign_key :charging_sessions, :users, column: :reviewed_by_id, validate: false
    validate_foreign_key :charging_sessions, :users
  end
end
