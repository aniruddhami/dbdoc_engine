# Migration to create the db_design_dynamic_tables table
# This table will store dynamic tables within the db_design_table_groups, including table name, description, and creator information.
class CreateDbDesignDynamicTables < ActiveRecord::Migration[7.0]
  def change
    create_table :db_design_dynamic_tables do |t|
      t.string :table_name, null: false, comment: "Unique table name identifier"
      t.string :physical_table_name, null: false, comment: "Japanese table name"
      t.references :db_design_table_group, null: false, foreign_key: true, comment: "Foreign key to table group"
      t.text :description, comment: "Optional description for the table"
      t.string :created_by, null: false, comment: "Username or ID of the creator"
      t.string :updated_by, comment: "Username or ID of the person who last updated the table"
      t.datetime :deleted_at, index: true, comment: "Timestamp for soft deletion"

      t.timestamps
    end

    add_index :db_design_dynamic_tables, :table_name, unique: true
  end
end
