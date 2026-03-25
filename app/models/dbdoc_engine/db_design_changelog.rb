# Model for logging changes made to tables, table groups, and columns.
# It tracks actions such as create, update, and delete, and stores related metadata like entity names,
# descriptions, and the user who made the changes.
module DbdocEngine
  class DbDesignChangelog < ApplicationRecord
    self.table_name = 'db_design_changelogs'
    # Constants for action types
    ACTION_CREATE = 'create'.freeze
    ACTION_UPDATE = 'update'.freeze
    ACTION_DELETE = 'delete'.freeze

    # Constants for entity types
    ENTITY_TABLE_GROUP = 'table_group'.freeze
    ENTITY_TABLE = 'table'.freeze
    ENTITY_COLUMN = 'column'.freeze

    # Validations
    validates :change_timestamp, presence: true

    # Ensures action type is present and valid
    validates :action_type, presence: true, inclusion: { in: [ACTION_CREATE, ACTION_UPDATE, ACTION_DELETE] }

    # Ensures entity type is present and valid
    validates :entity_type, presence: true, inclusion: { in: [ENTITY_TABLE_GROUP, ENTITY_TABLE, ENTITY_COLUMN] }

    # Ensures entity name is provided
    validates :entity_name, presence: true

    # Ensures a description of the change is provided
    validates :description, presence: true

    # Ensures the name of the user who made the change is provided
    validates :changed_by, presence: true

    # Helper method to create changelog entry
    def self.log_change(*args)
      DbdocEngine::DbDesignChangelogQueries.log_change(*args)
    end

    def self.filtered_changelogs(params)
      DbdocEngine::DbDesignChangelogQueries.filtered_changelogs(params)
    end
  end
end
