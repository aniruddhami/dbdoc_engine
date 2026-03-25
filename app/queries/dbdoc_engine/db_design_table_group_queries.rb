# queries/db_design_table_group_queries.rb

# Query class handling database operations for table groups and their associations
module DbdocEngine
  class DbDesignTableGroupQueries
    # Eager loading configuration for tables and columns associations
    TABLE_INCLUDES = { db_design_dynamic_tables: :db_design_dynamic_columns }.freeze

    class << self
      # Centralized model reference for table groups
      # @return [Class] DbDesignTableGroup model class
      def model
        DbDesignTableGroup
      end

      # Fetch all table groups with their associated tables and columns
      # @return [ActiveRecord::Relation] Collection of groups with eager-loaded associations
      def all_groups_with_tables_and_columns
        model.includes(TABLE_INCLUDES).all
      end

      # Find a specific group by ID with preloaded tables and columns
      # @param id [Integer] Group ID to find
      # @return [DbDesignTableGroup, nil] Found group or nil
      def find_group_with_tables_and_columns(id)
        model.includes(TABLE_INCLUDES).find_by(id: id)
      end

      # Count all active (non-deleted) table groups
      # @return [Integer] Total count of active groups
      def count_all_groups
        model.count
      end

      # Retrieve lightweight group data for selection lists
      # @return [ActiveRecord::Relation] Collection of groups with only ID and name
      def select_all_groups
        model.select(:id, :group_name)
      end

      # Find a group including soft-deleted records
      # @param id [Integer] Group ID to find
      # @return [DbDesignTableGroup] Group including soft-deleted ones
      def find_with_deleted(id)
        model.with_deleted.find(id)
      end

      # Unified search across groups with optional deleted records
      # @param search_term [String] Optional search string
      # @param include_deleted [Boolean] Flag to include soft-deleted records
      # @return [ActiveRecord::Relation] Filtered collection of groups
      def search_all_groups(search_term = nil, include_deleted = false)
        query = include_deleted ? model.with_deleted : model.all
        query = apply_search_scope(query, search_term)
        query.order(Arel.sql("LOWER(group_name) ASC")) # Add ordering here
      end

      # Search specifically in soft-deleted groups
      # @param search_term [String] Optional search string
      # @return [ActiveRecord::Relation] Filtered collection of deleted groups
      def search_deleted_groups(search_term = nil)
        apply_search_scope(model.only_deleted, search_term)
      end

      # Get group names excluding a specific entry
      # @param excluded_id [Integer] ID to exclude from results
      # @return [Array<String>] Array of group names
      def group_names_except(excluded_id)
        model.where.not(id: excluded_id).pluck(:group_name)
      end

      # Find group name by ID
      # @param group_id [Integer] Group ID to lookup
      # @return [String, nil] Group name or nil
      def find_group_name(group_id)
        model.find_by(id: group_id)&.group_name
      end

      # Check if a group name exists in active records
      # @param group_name [String] Name to check for existence
      # @return [Boolean] Existence status
      def group_exists?(group_name)
        model.without_deleted.where(group_name: group_name).exists?
      end

      # Create a new table group
      # @param params [Hash] Group attributes
      # @return [DbDesignTableGroup] New group instance (persisted if valid)
      def create_table_group(params)
        model.new(params).tap(&:save)
      end

      # Update existing table group
      # @param table_group [DbDesignTableGroup] Group instance to update
      # @param params [Hash] New attributes
      # @return [Boolean] Update success status
      def update_table_group(table_group, params)
        table_group.update(params)
      end

      # Soft delete a table group
      # @param table_group [DbDesignTableGroup] Group to mark as deleted
      # @return [Boolean] Deletion success status
      def soft_delete(table_group)
        table_group.soft_delete
      end

      # Restore a soft-deleted group
      # @param table_group [DbDesignTableGroup] Group to restore
      # @return [Boolean] Restoration success status
      def restore(table_group)
        table_group.restore
      end

      # Permanently delete a group
      # @param table_group [DbDesignTableGroup] Group to destroy
      # @return [Boolean] Deletion success status
      def permanent_delete(table_group)
        table_group.destroy
      end

      # Get all groups for selection dropdowns
      # @return [ActiveRecord::Relation] Ordered list of groups with ID and name
      def all_groups_for_selection
        model.select(:id, :group_name).order(:group_name)
      end

      # Find group with associated tables
      # @param group_id [Integer] Group ID to find
      # @return [DbDesignTableGroup] Group with associated tables
      def find_group_with_tables(group_id)
        model.includes(:db_design_dynamic_tables).find(group_id)
      end

      def groups_with_tables_having_columns
        model.includes(db_design_dynamic_tables: :db_design_dynamic_columns)
             .references(:db_design_dynamic_tables)
             .where(db_design_dynamic_tables: { deleted_at: nil })
      end

      private

      # Internal search scope handler
      # @param query [ActiveRecord::Relation] Base query to modify
      # @param search_term [String] Search string for filtering
      # @return [ActiveRecord::Relation] Modified query with search filters
      def apply_search_scope(query, search_term)
        return query if search_term.blank?

        query.where("group_name ILIKE ?", "%#{search_term.strip}%")
      end
    end
  end
end
