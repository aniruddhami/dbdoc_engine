class AddMissingIndexesToDbdocTables < ActiveRecord::Migration[8.0]
  def change
    add_index :db_design_changelogs, :action_type,
              name: "index_db_design_changelogs_on_action_type"

    add_index :db_design_changelogs, [:action_type, :change_timestamp],
              name: "index_db_design_changelogs_on_action_type_and_timestamp",
              order: { change_timestamp: :desc }

    add_index :db_design_changelogs, :changed_by,
              name: "index_db_design_changelogs_on_changed_by"

    add_index :db_design_dynamic_columns, [:foreign_table_name, :foreign_column_name],
              name: "index_dynamic_columns_on_fk_table_and_column"

    add_index :db_design_dynamic_columns, :is_foreign_key,
              name: "index_db_design_dynamic_columns_on_is_foreign_key"

    add_index :db_design_table_groups, :group_name,
              unique: true,
              name: "index_db_design_table_groups_on_group_name"
  end
end
