class CreateIdTags < ActiveRecord::Migration[8.1]
  def change
    create_table :id_tags do |t|
      t.references :customer, null: false, foreign_key: true
      t.string :code, null: false, limit: 20
      t.string :status, null: false, default: "active"
      t.timestamps
    end
    add_index :id_tags, :code, unique: true
    add_check_constraint :id_tags, "code = upper(code)", name: "id_tags_code_capitals_check"
    add_check_constraint :id_tags, "status IN ('active', 'blocked')", name: "id_tags_status_check"
  end
end
