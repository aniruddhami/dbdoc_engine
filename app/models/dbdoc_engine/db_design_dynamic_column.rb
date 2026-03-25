# Model for dynamically created columns
module DbdocEngine
  class DbDesignDynamicColumn < ApplicationRecord
    include DbdocEngine::Concerns::SoftDeletable
    self.table_name = 'db_design_dynamic_columns'
    
    # Constants for relationship types
    RELATIONSHIP_ONE_TO_ONE = 'one_to_one'.freeze
    RELATIONSHIP_ONE_TO_MANY = 'one_to_many'.freeze
    RELATIONSHIP_MANY_TO_ONE = 'many_to_one'.freeze
    RELATIONSHIP_MANY_TO_MANY = 'many_to_many'.freeze
    RELATIONSHIP_TYPES = [RELATIONSHIP_ONE_TO_ONE, RELATIONSHIP_ONE_TO_MANY, RELATIONSHIP_MANY_TO_ONE, RELATIONSHIP_MANY_TO_MANY].freeze
    
    # Association: Each column belongs to a dynamic table
    belongs_to :db_design_dynamic_table

    # === Validations ===

    # Ensures the column name is present, unique within the table, and follows naming conventions
    validates :column_name,
              presence: true,
              uniqueness: { scope: :db_design_dynamic_table_id },
              format: { with: /\A[a-z_]+\z/ }

    # Ensures the physical column name is present
    validates :physical_column_name, presence: true

    # Ensures a data type is selected
    validates :data_type, presence: true

    # Ensures the creator's name is recorded
    validates :created_by, presence: true

    # Ensures foreign key constraints are properly defined when applicable
    validates :foreign_table_name, presence: true, if: -> { is_foreign_key }
    validates :foreign_column_name, presence: true, if: -> { is_foreign_key }
    
    # Validates relationship_type when it's a foreign key
    validates :relationship_type, inclusion: { in: RELATIONSHIP_TYPES }, if: -> { is_foreign_key && relationship_type.present? }

    # === Callbacks ===

    # Normalizes column name format before saving
    before_save :normalize_column_name

    # Prevents deletion if the column is referenced as a foreign key
    before_destroy :check_foreign_key_dependencies

    # Logs changes after creation, update, and deletion
    after_create :log_creation
    after_update :log_update
    before_destroy :log_deletion

    # Default scope to exclude soft-deleted records
    default_scope { without_deleted }

    private

    # Converts column name to lowercase and replaces spaces with underscores
    def normalize_column_name
      self.column_name = column_name.downcase.gsub(/\s+/, '_')
    end

    # Prevents deletion if the column is referenced as a foreign key in another table
    def check_foreign_key_dependencies
      table_name = db_design_dynamic_table.table_name
      return unless DbdocEngine::DbDesignDynamicColumnQueries.column_referenced_as_foreign_key?(table_name, column_name)

      errors.add(:base, "Cannot delete column '#{column_name}' because it is referenced as a foreign key in another table.")
      throw :abort
    end

    # Logs column creation in the changelog
    def log_creation
      table_name = db_design_dynamic_table.table_name
      entity_name = "#{table_name}.#{column_name}"

      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_CREATE,
        DbDesignChangelog::ENTITY_COLUMN,
        entity_name,
        "Added column '#{column_name}' to table '#{table_name}'",
        created_by,
        nil,
        {
          column_name: column_name,
          physical_column_name: physical_column_name,
          data_type: data_type,
          length: length,
          decimal_precision: decimal_precision,
          is_primary_key: is_primary_key,
          is_foreign_key: is_foreign_key,
          foreign_table_name: foreign_table_name,
          foreign_column_name: foreign_column_name,
          relationship_type: relationship_type,
          not_null: not_null,
          default_value: default_value,
          sample_value: sample_value,
          description: description
        }
      )
    end

    # Logs updates to column attributes in the changelog
    def log_update
      changes_data = collect_attribute_changes
      return unless changes_data[:changes_desc].any?
    
      # Use updated_by from the associated dynamic_table instead of created_by
      user_who_updated = db_design_dynamic_table&.updated_by || updated_by || created_by
    
      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_UPDATE,
        DbDesignChangelog::ENTITY_COLUMN,
        changes_data[:entity_name],
        "Updated column '#{column_name}' in table '#{changes_data[:table_name]}': #{changes_data[:changes_desc].join(', ')}",
        user_who_updated,
        changes_data[:previous_values],
        changes_data[:new_values]
      )
    end

    # Collects changes to column attributes for logging
    def collect_attribute_changes
      table_name = db_design_dynamic_table.table_name
      entity_name = "#{table_name}.#{column_name}"
      changes_desc = []
      previous_values = {}
      new_values = {}

      # Mapping attribute names to human-readable labels for logging
      attribute_mappings.each do |attr, label|
        next unless saved_change_to_attribute?(attr.to_s)

        old_val, new_val = saved_change_to_attribute(attr.to_s)

        # Format boolean values for better readability
        if [true, false].include?(old_val)
          old_val = old_val ? 'Yes' : 'No'
          new_val = new_val ? 'Yes' : 'No'
        end

        changes_desc << "#{label} changed from '#{old_val}' to '#{new_val}'"
        previous_values[attr] = old_val
        new_values[attr] = new_val
      end

      {
        table_name: table_name,
        entity_name: entity_name,
        changes_desc: changes_desc,
        previous_values: previous_values,
        new_values: new_values
      }
    end

    # Define attribute mappings for logging
    def attribute_mappings
      {
        column_name: 'name',
        physical_column_name: 'physical name',
        data_type: 'data type',
        length: 'length',
        decimal_precision: 'decimal_precision',
        is_primary_key: 'primary key status',
        is_foreign_key: 'foreign key status',
        foreign_table_name: 'foreign table',
        foreign_column_name: 'foreign column',
        relationship_type: 'relationship type',
        is_candidate_key: 'candidate key status',
        is_unique_key: 'unique key status',
        is_indexed: 'index status',
        not_null: 'nullable status',
        default_value: 'default value',
        sample_value: 'sample value',
        description: 'description'
      }
    end

    # Logs column deletion in the changelog
    def log_deletion
      table_name = db_design_dynamic_table.table_name
      entity_name = "#{table_name}.#{column_name}"

      DbdocEngine::DbDesignChangelogQueries.log_change(
        DbDesignChangelog::ACTION_DELETE,
        DbDesignChangelog::ENTITY_COLUMN,
        entity_name,
        "Deleted column '#{column_name}' from table '#{table_name}'",
        created_by,
        {
          column_name: column_name,
          physical_column_name: physical_column_name,
          data_type: data_type,
          length: length,
          decimal_precision: decimal_precision,
          is_primary_key: is_primary_key,
          is_foreign_key: is_foreign_key,
          foreign_table_name: foreign_table_name,
          foreign_column_name: foreign_column_name,
          relationship_type: relationship_type,
          not_null: not_null,
          default_value: default_value,
          sample_value: sample_value,
          description: description
        },
        nil
      )
    end
  end
end