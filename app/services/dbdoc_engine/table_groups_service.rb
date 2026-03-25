# Service for table groups controller
module DbdocEngine
  class TableGroupsService
    def initialize(params)
      @params = params
      @errors = []
    end

    # Fetch table groups with optional search and soft-delete filters
    def fetch_table_groups
      showing_deleted = @params[:show_deleted] == "true"
      query = DbdocEngine::DbDesignTableGroupQueries.search_all_groups(@params[:search], showing_deleted)
      [ query.page(@params[:page]).per(6), showing_deleted ]
    end

    # Fetch only soft-deleted table groups
    def fetch_deleted_groups
      query = DbdocEngine::DbDesignTableGroupQueries.search_deleted_groups(@params[:search])
      query.page(@params[:page]).per(5)
    end

    # Create a new table group
    def create_group
      table_group = DbdocEngine::DbDesignTableGroupQueries.create_table_group(table_group_params)
      if table_group.persisted?
        { success: true, message: I18n.t("dbdoc.group_creation") }
      else
        { success: false, errors: table_group.errors.full_messages, table_group: table_group }
      end
    end

    # Update an existing table group
    def update_group(table_group)
      if DbdocEngine::DbDesignTableGroupQueries.update_table_group(table_group, table_group_params)
        { success: true, message: I18n.t("dbdoc.group_updation") }
      else
        { success: false, errors: table_group.errors.full_messages, table_group: table_group }
      end
    end

    # Soft delete a table group
    def delete_group(table_group)
      # Check if the group has any active tables
      if DbdocEngine::DbDesignDynamicTableQueries.group_has_active_tables?(table_group.id, false)
        add_error(I18n.t("dbdoc.group_delete_validation"))
        return failure_result
      end

      # Store original name before changing it
      original_name = table_group.group_name

      # Append ID to the group name for soft deletion
      new_name = "#{original_name}_deleted_#{table_group.id}"

      # Update the group name before soft deletion
      table_group.group_name = new_name

      if table_group.soft_delete
        # Log the soft deletion to changelog
        DbdocEngine::DbDesignChangelogQueries.log_change(
          DbDesignChangelog::ACTION_DELETE,
          DbDesignChangelog::ENTITY_TABLE_GROUP,
          original_name,
          "Soft deleted table group '#{original_name}'",
          table_group.updated_by,
          {
            group_name: original_name,
            group_color: table_group.group_color,
            deleted: true
          },
          nil
        )
        { success: true, message: I18n.t("dbdoc.group_deletion") }
      else
        add_error("Unable to delete table group.")
        failure_result
      end
    end

    # Restore a soft-deleted table group
    def restore_group(table_group)
      # Extract the original name from the current name
      original_name = extract_original_name(table_group.group_name)

      # Check if another group with the same name exists
      if DbdocEngine::DbDesignTableGroupQueries.group_exists?(original_name)
        add_error(I18n.t("dbdoc.group_restore_validation"))
        return failure_result
      end

      # Restore the original name
      table_group.group_name = original_name

      # Use query class for restoration
      if DbdocEngine::DbDesignTableGroupQueries.restore(table_group)
        # Use query class for logging
        DbdocEngine::DbDesignChangelogQueries.log_change(
          DbDesignChangelog::ACTION_UPDATE,
          DbDesignChangelog::ENTITY_TABLE_GROUP,
          original_name,
          "Restored deleted table group '#{original_name}'",
          "Super Admin",
          { deleted: true, group_name: table_group.group_name },
          { deleted: false, group_name: original_name }
        )
        message = I18n.t("dbdoc.success.group_restored", original_name: original_name)
        { success: true, message: message }
      else
        add_error("Unable to restore group '#{original_name}'.")
        failure_result
      end
    end

    # Permanently delete a table group
    def permanent_delete_group(table_group)
      # Check if the group has any associated tables (including soft-deleted ones)
      if DbdocEngine::DbDesignDynamicTableQueries.group_has_active_tables?(table_group.id, true)
        add_error(I18n.t("dbdoc.group_permanent_delete_validation"))
        return failure_result
      end

      # Extract the original name from the current name
      original_name = extract_original_name(table_group.group_name)

      # Store table group info before destruction for logging
      group_info = {
        group_name: original_name,
        group_color: table_group.group_color,
        permanently_deleted: true
      }

      # Use query class for permanent deletion
      if DbdocEngine::DbDesignTableGroupQueries.permanent_delete(table_group)
        # Use query class for logging
        DbdocEngine::DbDesignChangelogQueries.log_change(
          DbDesignChangelog::ACTION_DELETE,
          DbDesignChangelog::ENTITY_TABLE_GROUP,
          original_name,
          "Permanently deleted table group '#{original_name}'",
          "Super Admin",
          group_info,
          nil
        )
        message = I18n.t("dbdoc.success.table_group_permanently_deleted", original_name: original_name)
        { success: true, message: message }
      else
        add_error("Unable to permanently delete table group '#{original_name}'.")
        failure_result
      end
    end

    # Get existing group names, excluding the current one being edited
    def existing_group_names
      DbdocEngine::DbDesignTableGroupQueries.group_names_except(@params[:id])
    end

    private

    # Extract the original group name from a deleted group name
    def extract_original_name(deleted_name)
      # Pattern for names like "original_name_deleted_123"
      if deleted_name =~ /(.+)_deleted_\d+$/
        ::Regexp.last_match(1) # Return the captured group (everything before "_deleted_")
      else
        deleted_name # If pattern doesn't match, return the name as is
      end
    end

    # Check if there's already a group with the given name
    def name_conflict?(group_name)
      DbdocEngine::DbDesignTableGroupQueries.group_exists?(group_name)
    end

    # Strong parameters
    def table_group_params
      @params.require(:db_design_table_group).permit(:group_name, :group_color, :created_by, :updated_by)
    end

    def associated_tables?(table_group, include_deleted = false)
      DbdocEngine::DbDesignDynamicTableQueries.group_has_active_tables?(table_group.id, include_deleted)
    end

    # Adds an error message to the errors array
    def add_error(message)
      @errors ||= []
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
