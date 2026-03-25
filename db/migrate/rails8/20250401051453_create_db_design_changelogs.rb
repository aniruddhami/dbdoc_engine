# Migration to create the db_design_changelogs table
# This table stores logs of changes made to database design objects (e.g., tables, columns, groups).
# It includes metadata about the change such as the timestamp, action type (create, update, delete),
# entity type (table_group, table, column), entity name, a description of the change, and who made the change.
# Previous and new values are stored for tracking updates and deletions.
class CreateDbDesignChangelogs < ActiveRecord::Migration[8.0]
  def change
    create_table :db_design_changelogs do |t|
      t.datetime :change_timestamp, null: false, comment: 'Timestamp when the change was made'
      t.string :action_type, null: false, comment: 'Type of action (create, update, delete)'
      t.string :entity_type, null: false, comment: 'Type of entity affected (table_group, table, column)'
      t.string :entity_name, null: false, comment: 'Descriptive name of the entity (e.g., table_name, column_name)'
      t.text :description, null: false, comment: 'Detailed explanation of the change'
      t.string :changed_by, null: false, comment: 'User responsible for the change'
      t.json :previous_values, comment: 'Stores previous values for updates or deletions'
      t.json :new_values, comment: 'Stores new values for create or update actions'

      t.timestamps
    end

    # Adding indices to improve query performance
    add_index :db_design_changelogs, :change_timestamp
    add_index :db_design_changelogs, :entity_type
    add_index :db_design_changelogs, :entity_name
  end
end
