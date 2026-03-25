# Migration to create the db_design_dynamic_columns table
# This table stores columns for dynamic tables in the db_design schema.
# It includes metadata about the columns, such as name, data type, constraints (primary key, foreign key, not null, etc.),
# and other properties (like description and creator information).
class CreateDbDesignDynamicColumns < ActiveRecord::Migration[8.0]
  def change
    create_table :db_design_dynamic_columns do |t|
      t.references :db_design_dynamic_table, null: false, foreign_key: true, comment: "Reference to the parent dynamic table"
      t.string :column_name, null: false, comment: "Logical or display name for the column"
      t.string :physical_column_name, null: false, comment: "Actual physical name used in DB schema"
      t.string :data_type, null: false, comment: "Data type of the column"
      t.integer :length, comment: "Optional field length or size (if applicable)"
      t.integer :decimal_precision, comment: "decimal precision for floating point numbers"
      t.boolean :is_primary_key, default: false, comment: "Marks column as primary key"
      t.boolean :is_foreign_key, default: false, comment: "Marks column as foreign key"
      t.string :foreign_table_name, comment: "Referenced table name (if foreign key)"
      t.string :foreign_column_name, comment: "Referenced column name (if foreign key)"
      t.string :relationship_type, comment: "Type of relationship (one-to-one, one-to-many, many-to-one, many-to-many) for foreign keys"
      t.boolean :is_candidate_key, default: false, comment: "Marks column as a candidate key"
      t.boolean :is_unique_key, default: false, comment: "Marks column as a unique key"
      t.boolean :is_indexed, default: false, comment: "Marks column for indexing"
      t.boolean :not_null, default: false, comment: "NOT NULL constraint"
      t.string :default_value, comment: "Default value for the column"
      t.string :sample_value, comment: "Sample value for the column"
      t.text :description, comment: "Optional description for the column"
      t.string :created_by, null: false, comment: "Username or ID of the creator"
      t.datetime :deleted_at, index: true, comment: "Timestamp for soft deletion"

      t.timestamps
    end

    add_index :db_design_dynamic_columns, [ :db_design_dynamic_table_id, :column_name ], unique: true, name: "index_dynamic_columns_on_table_and_column"
  end
end
