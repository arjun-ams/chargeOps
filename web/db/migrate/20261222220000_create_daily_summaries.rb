class CreateDailySummaries < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_summaries do |t|
      t.date :day, null: false
      t.jsonb :stats, null: false
      t.text :body, null: false
      t.string :llm_model, null: false
      t.datetime :posted_at
      t.timestamps
    end
    add_index :daily_summaries, :day, unique: true
  end
end
