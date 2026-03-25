# Model for dynamic tables
module DbdocEngine
  class DbDesignDynamicTable < ApplicationRecord
    # Include concern to support soft deletion functionality
    include DbdocEngine::Concerns::SoftDeletable
    self.table_name = 'db_design_dynamic_tables'
    # Associations
    belongs_to :db_design_table_group
    has_many :db_design_dynamic_columns, dependent: :destroy

    # Validations
    validates :table_name, presence: true, uniqueness: { case_sensitive: false },
                          format: { with: /\A[a-z0-9_]+\z/ } # Only lowercase and underscores allowed
    validates :created_by, presence: true
    validates :physical_table_name, presence: true
    validates :db_design_table_group_id, presence: true

    # Accept nested attributes for associated models
    accepts_nested_attributes_for :db_design_dynamic_columns, allow_destroy: true

    # Lifecycle callbacks
    before_save :normalize_table_name
    before_destroy :prevent_deletion_if_referenced
    before_destroy :log_deletion
    after_create :log_creation
    after_update :log_update

    # Scope to exclude soft-deleted records
    default_scope { without_deleted }

    private

    # Normalize the table name: downcase, remove extra spaces, convert spaces to underscores
    def normalize_table_name
      self.table_name = table_name.downcase.strip.gsub(/\s+/, '_').gsub(/_{2,}/, '_')
    end

    # Prevent deletion if this table is referenced by any foreign key in another table
    def prevent_deletion_if_referenced
      DbDesignDynamicColumn.joins(:referencing_relations).where(db_design_dynamic_table_id: id)
      # NOTE: You might want to add a condition to actually abort deletion with an error here.
    end

    # Log creation of a new dynamic table
    def log_creation
      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_CREATE,
        DbDesignChangelog::ENTITY_TABLE,
        table_name,
        "Created new table '#{table_name}'",
        created_by,
        nil,
        {
          table_name: table_name,
          group_id: db_design_table_group_id,
          description: description
        }
      )
    end

    # Log updates with a summary of changes
    def log_update
      changes_desc = []
      previous_values = {}
      new_values = {}

      # Track table name change
      if saved_change_to_table_name?
        old_name, new_name = saved_change_to_table_name
        changes_desc << "name changed from '#{old_name}' to '#{new_name}'"
        previous_values[:table_name] = old_name
        new_values[:table_name] = new_name
      end

      # Track table group change
      if saved_change_to_db_design_table_group_id?
        old_group_id, new_group_id = saved_change_to_db_design_table_group_id
        old_group = DbdocEngine::DbDesignTableGroupQueries.find_group_name(old_group_id) || 'unknown'
        new_group = DbdocEngine::DbDesignTableGroupQueries.find_group_name(new_group_id) || 'unknown'
        changes_desc << "group changed from '#{old_group}' to '#{new_group}'"
        previous_values[:group_id] = old_group_id
        new_values[:group_id] = new_group_id
      end

      # Track description change
      if saved_change_to_description?
        old_desc, new_desc = saved_change_to_description
        changes_desc << 'description updated'
        previous_values[:description] = old_desc
        new_values[:description] = new_desc
      end

      # Only log if there are changes
      return unless changes_desc.any?

      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_UPDATE,
        DbDesignChangelog::ENTITY_TABLE,
        table_name,
        "Updated table '#{table_name}': #{changes_desc.join(', ')}",
        updated_by,
        previous_values,
        new_values
      )
    end

    # Log deletion of the dynamic table
    def log_deletion
      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_DELETE,
        DbDesignChangelog::ENTITY_TABLE,
        table_name,
        "Deleted table '#{table_name}'",
        updated_by,
        {
          table_name: table_name,
          group_id: db_design_table_group_id,
          description: description
        },
        nil
      )
    end
  end
end
