# Migration to create the db_design_table_groups table
# This table will store groups for organizing database designs, including a group name and color identifier.
class CreateDbDesignTableGroups < ActiveRecord::Migration[7.0]
  def change
    create_table :db_design_table_groups do |t|
      t.string :group_name, null: false, comment: "Group name for logical grouping of tables"
      t.string :group_color, null: false, comment: "Color identifier for UI representation"
      t.string :created_by, comment: "Username or ID of the creator"
      t.string :updated_by, comment: "Username or ID of the user who last updated the record"
      t.datetime :deleted_at, index: true, comment: "Timestamp for soft deletion"

      t.timestamps  # created_at and updated_at
    end
  end
end
