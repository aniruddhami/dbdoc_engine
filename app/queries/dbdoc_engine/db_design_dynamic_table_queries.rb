# queries/db_design_dynamic_table_queries.rb

# Query class handling database operations for dynamic tables and their relationships
module DbdocEngine
  class DbDesignDynamicTableQueries
    # Associations to eager load with table queries
    INCLUDES_ASSOCIATIONS = %i[db_design_dynamic_columns db_design_table_group].freeze

    class << self
      # Centralized access to the DynamicTable model class
      # @return [Class] DbDesignDynamicTable model class
      def model
        DbDesignDynamicTable
      end

      # Count tables belonging to a specific group
      # @param group [DbDesignTableGroup] Group to count tables for
      # @return [Integer] Number of tables in the group
      def count_tables_in_group(group, include_deleted = false)
        if include_deleted
          group.db_design_dynamic_tables.with_deleted.size
        else
          group.db_design_dynamic_tables.size
        end
      end

      # Find a table by ID with eager-loaded columns and group
      # @param id [Integer] Table ID to find
      # @return [DbDesignDynamicTable, nil] Found table or nil
      def find_table_with_columns_and_group(id)
        model.includes(INCLUDES_ASSOCIATIONS).find_by(id: id)
      end

      # Get all active tables with their columns and groups
      # @return [ActiveRecord::Relation] Collection of tables with associations
      def all_tables_with_columns_and_groups
        model.includes(INCLUDES_ASSOCIATIONS)
      end

      # Ordered table groups with associated tables
      def all_tables_ordered_by_group
        model.includes(INCLUDES_ASSOCIATIONS)
            .joins(:db_design_table_group)
            .order(Arel.sql('LOWER(db_design_table_groups.group_name) ASC,
                            LOWER(db_design_dynamic_tables.table_name) ASC'))
      end

      # Get soft-deleted tables with their associations
      # @return [ActiveRecord::Relation] Collection of deleted tables
      def all_deleted_tables_with_columns_and_groups
        model.with_deleted.only_deleted.includes(INCLUDES_ASSOCIATIONS)
      end

      # Count all active tables
      # @return [Integer] Total active table count
      def count_all_tables
        model.count
      end

      # Count all soft-deleted tables
      # @return [Integer] Total deleted table count
      def count_all_deleted_tables
        model.with_deleted.only_deleted.count
      end

      # Find table including soft-deleted records
      # @param id [Integer] Table ID to find
      # @return [DbDesignDynamicTable] Table with deleted records
      def find_table_with_deleted(id)
        model.with_deleted.find(id)
      end

      # Get all tables except specified ID
      # @param id [Integer] Table ID to exclude
      # @return [ActiveRecord::Relation] Tables excluding specified ID
      def find_all_except(id)
        model.where.not(id: id)
      end

      # Find table by its name
      # @param table_name [String] Name to search for
      # @return [DbDesignDynamicTable, nil] Matching table or nil
      def find_by_table_name(table_name)
        model.find_by(table_name: table_name)
      end

      # Check if a column is referenced as foreign key
      # @param table_name [String] Source table name
      # @param column_name [String] Column name to check
      # @param only_active [Boolean] Only check active tables
      # @return [Boolean] Reference existence status
      def check_column_is_referenced(table_name, column_name, only_active: false)
        query = DbDesignDynamicColumn.where(
          foreign_table_name: table_name,
          foreign_column_name: column_name
        )

        query = active_tables_scope(query) if only_active
        query.exists?
      end

      # Get group name for a table group ID
      # @param group_id [Integer] Group ID to lookup
      # @return [String, nil] Group name or nil
      def find_table_group_name(group_id)
        DbDesignTableGroupQueries.find_group_name(group_id)
      end

      # Get table name by ID
      # @param table_id [Integer] Table ID to lookup
      # @return [String, nil] Table name or nil
      def find_table_name(table_id)
        model.find_by(id: table_id)&.table_name
      end

      # Check if group contains active/non-deleted tables
      # @param group_id [Integer] Group ID to check
      # @param include_deleted [Boolean] Include deleted tables in check
      # @return [Boolean] Existence status
      def group_has_active_tables?(group_id, include_deleted = false)
        query = model.where(db_design_table_group_id: group_id)
        query = include_deleted ? query.with_deleted : query.without_deleted
        query.exists?
      end

      # Find table with eager-loaded group information
      # @param id [Integer] Table ID to find
      # @return [DbDesignDynamicTable] Table with group association
      def find_table_with_group(id)
        model.includes(:db_design_table_group).find(id)
      end

      # Filter relation by group ID
      # @param relation [ActiveRecord::Relation] Base query to filter
      # @param group_id [Integer] Group ID to filter by
      # @return [ActiveRecord::Relation] Filtered query
      def filter_by_group(relation, group_id)
        relation.where(db_design_table_group_id: group_id)
      end

      # Search tables by name or group name
      # @param relation [ActiveRecord::Relation] Base query to search
      # @param search_term [String] Term to search for
      # @return [ActiveRecord::Relation] Modified query with search filters
      def search_tables(relation, search_term)
        return relation if search_term.blank?

        sanitized_term = "%#{search_term.downcase}%"
        relation.left_joins(:db_design_table_group)
                .where("LOWER(db_design_dynamic_tables.table_name) LIKE :term OR LOWER(db_design_table_groups.group_name) LIKE :term",
                      term: sanitized_term)
      end

      def active_tables_with_columns
        model.where(deleted_at: nil)
             .where(
               "EXISTS (SELECT 1 FROM db_design_dynamic_columns " \
               "WHERE db_design_dynamic_columns.db_design_dynamic_table_id = db_design_dynamic_tables.id)"
             )
      end

      def table_exists?(table_name)
        model.exists?(table_name: table_name, deleted_at: nil)
      end

      private

      # Scope query to active tables only
      # @param query [ActiveRecord::Relation] Query to modify
      # @return [ActiveRecord::Relation] Scoped query
      def active_tables_scope(query)
        query.joins(:db_design_dynamic_table)
            .where(db_design_dynamic_tables: { deleted_at: nil })
      end

      # Check for table references (private implementation)
      # @param table_id [Integer] Table ID to check
      # @return [Boolean] Reference existence status
      def check_table_references(_table_id)
        DbDesignDynamicColumn
          .joins(:db_design_dynamic_table)
          .where(foreign_table_name: table.table_name)
          .exists?
      end

      # Find table with columns and group (private implementation)
      # @param id [Integer] Table ID to find
      # @return [DbDesignDynamicTable, nil] Found table or nil
      def find_with_columns_and_group(id)
        model.includes(INCLUDES_ASSOCIATIONS).find_by(id: id)
      end
    end
  end
end
