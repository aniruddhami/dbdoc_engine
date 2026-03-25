# Service for managing table lifecycle operations
module DbdocEngine
  class TableManagementService
    attr_reader :table, :errors

    def initialize(table)
      @table = table
      @errors = []
    end

    # Soft deletes a table if it's not referenced by other tables
    def soft_delete
      if foreign_key_dependencies?
        add_error(I18n.t("dbdoc.errors.messages.cannot_delete_referenced_table", table_name: table.table_name))
        return failure_result
      end

      # Store original name before changing it
      original_name = table.table_name

      # Append ID to the table name for soft deletion
      new_name = "#{original_name}_deleted_#{table.id}"

      if table.update(table_name: new_name, deleted_at: Time.current)
        # Log the soft deletion to changelog
        DbDesignChangelog.log_change(
          DbDesignChangelog::ACTION_DELETE,
          DbDesignChangelog::ENTITY_TABLE,
          original_name,
          "Soft deleted table '#{original_name}'",
          table.updated_by,
          {
            table_name: original_name,
            group_id: table.db_design_table_group_id,
            description: table.description,
            deleted: true
          },
          nil
        )
        success_result
      else
        add_error("Unable to delete table '#{original_name}'.")
        failure_result
      end
    end

    # Permanently removes a table from the database
    def permanent_destroy
      # Extract original table name from the current name
      original_name = extract_original_name(table.table_name)

      table_info = {
        table_name: original_name,
        group_id: table.db_design_table_group_id,
        description: table.description,
        permanently_deleted: true
      }

      if table.destroy
        # Log the permanent deletion to changelog
        DbDesignChangelog.log_change(
          DbDesignChangelog::ACTION_DELETE,
          DbDesignChangelog::ENTITY_TABLE,
          original_name,
          "Permanently deleted table '#{original_name}'",
          "Super Admin",
          table_info,
          nil
        )
        success_result
      else
        add_error("Unable to permanently delete table '#{original_name}'.")
        failure_result
      end
    end

    # Restores a soft-deleted table
    def restore
      # Extract the original name from the current name
      original_name = extract_original_name(table.table_name)

      # Check if another table with the same name exists
      if name_conflict?(original_name)
        add_error(I18n.t("dbdoc.errors.messages.unable_to_restore_table_duplicate", original_name: original_name))
        return failure_result
      end

      # Check if the table's group is soft-deleted
      if table_group_is_deleted?
        group_name = get_table_group_name
        add_error(I18n.t("dbdoc.errors.messages.cannot_restore_table_deleted_group",
                        table_name: original_name,
                        group_name: group_name))
        return failure_result
      end

      if table.update(table_name: original_name, deleted_at: nil)
        # Log the restoration to changelog
        DbDesignChangelog.log_change(
          DbDesignChangelog::ACTION_UPDATE,
          DbDesignChangelog::ENTITY_TABLE,
          original_name,
          "Restored deleted table '#{original_name}'",
          "Super Admin",
          { deleted: true },
          { deleted: false }
        )
        success_result
      else
        add_error("Unable to restore table '#{original_name}'.")
        failure_result
      end
    end

    private

    # Extract the original table name from a deleted table name
    def extract_original_name(deleted_name)
      # Pattern for names like "original_name_deleted_123"
      if deleted_name =~ /(.+)_deleted_\d+$/
        ::Regexp.last_match(1) # Return the captured group (everything before "_deleted_")
      else
        deleted_name # If pattern doesn't match, return the name as is
      end
    end

    # Checks if any other table has a foreign key reference to this table
    def foreign_key_dependencies?
      # Check if any active (non-deleted) tables reference this table
      DbDesignDynamicColumn
        .joins(:db_design_dynamic_table)
        .where(foreign_table_name: table.table_name)
        .where(db_design_dynamic_tables: { deleted_at: nil })
        .exists?
    end

    # Check if there's already a table with the given name
    def name_conflict?(table_name)
      DbDesignDynamicTable
        .without_deleted
        .where(table_name: table_name)
        .where.not(id: table.id)
        .exists?
    end

    # Check if the table's group is soft-deleted
    def table_group_is_deleted?
      return false if table.db_design_table_group_id.blank?

      group = DbdocEngine::DbDesignTableGroup.with_deleted.find_by(id: table.db_design_table_group_id)
      group&.deleted_at.present?
    end

    # Get the table group name (including soft-deleted groups)
    def get_table_group_name
      return "Unknown Group" if table.db_design_table_group_id.blank?

      group = DbdocEngine::DbDesignTableGroup.with_deleted.find_by(id: table.db_design_table_group_id)
      if group
        # Extract original name if it's a deleted group name
        extract_original_group_name(group.group_name)
      else
        "Unknown Group"
      end
    end

    # Extract the original group name from a deleted group name
    def extract_original_group_name(deleted_name)
      # Pattern for names like "original_name_deleted_123"
      if deleted_name =~ /(.+)_deleted_\d+$/
        ::Regexp.last_match(1) # Return the captured group (everything before "_deleted_")
      else
        deleted_name # If pattern doesn't match, return the name as is
      end
    end

    # Adds an error message to the errors array
    def add_error(message)
      @errors << message
    end

    # Returns a success result
    def success_result
      { success: true }
    end

    # Returns a failure result with errors
    def failure_result
      { success: false, errors: @errors }
    end
  end
end
