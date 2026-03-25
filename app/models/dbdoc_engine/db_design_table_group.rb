# Model representing a group of dynamic tables
module DbdocEngine
  class DbDesignTableGroup < ApplicationRecord
    # Include concern to enable soft deletion functionality
    include DbdocEngine::Concerns::SoftDeletable
    self.table_name = 'db_design_table_groups'
    # Associations
    has_many :db_design_dynamic_tables, dependent: :destroy # Deleting a group will delete all its associated tables

    # Validations
    validates :group_name, presence: true, uniqueness: true # Ensure unique group name
    validates :group_color, presence: true # Group must have a color assigned
    validates :created_by, presence: true, if: :new_record? # Track who created the group
    validates :updated_by, presence: true, unless: :new_record?, on: :update

    # Callbacks
    after_create :log_creation # Log group creation
    after_update :log_update # Log group updates
    before_destroy :log_deletion # Log group deletion before removing it

    # Scope to exclude soft-deleted records from default queries
    default_scope { without_deleted }

    private

    # Log the creation of a new table group
    def log_creation
      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_CREATE,
        DbDesignChangelog::ENTITY_TABLE_GROUP,
        group_name,
        "Created new table group '#{group_name}'",
        created_by || updated_by || 'system', # Default to 'system' if no user info is available
        nil, # No previous values for creation
        { group_name: group_name, group_color: group_color } # New values being logged
      )
    end

    # Log changes made to the table group
    def log_update
      changes_desc = [] # Store descriptions of changes
      previous_values = {} # Store old values
      new_values = {} # Store new values

      # Track group name changes
      if saved_change_to_group_name?
        old_name, new_name = saved_change_to_group_name
        changes_desc << "name changed from '#{old_name}' to '#{new_name}'"
        previous_values[:group_name] = old_name
        new_values[:group_name] = new_name
      end

      # Track group color changes
      if saved_change_to_group_color?
        old_color, new_color = saved_change_to_group_color
        changes_desc << "color changed from '#{old_color}' to '#{new_color}'"
        previous_values[:group_color] = old_color
        new_values[:group_color] = new_color
      end

      # Only log updates if there are actual changes
      return unless changes_desc.any?

      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_UPDATE,
        DbDesignChangelog::ENTITY_TABLE_GROUP,
        group_name,
        "Updated table group '#{group_name}': #{changes_desc.join(', ')}",
        updated_by || 'system',
        previous_values,
        new_values
      )
    end

    # Log deletion of a table group
    def log_deletion
      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_DELETE,
        DbDesignChangelog::ENTITY_TABLE_GROUP,
        group_name,
        "Deleted table group '#{group_name}'",
        updated_by || 'system',
        { group_name: group_name, group_color: group_color }, # Old values being removed
        nil # No new values after deletion
      )
    end
  end
end
