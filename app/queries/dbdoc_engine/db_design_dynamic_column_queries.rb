# queries/db_design_dynamic_column_queries.rb

# Query class for dynamic column-related database operations
module DbdocEngine
  class DbDesignDynamicColumnQueries
    # Returns the DbDesignDynamicColumn model (centralized reference)
    def self.model
      DbDesignDynamicColumn
    end

    class << self
      # Counts the number of columns in the given table.
      # Uses .size to leverage eager-loaded associations when available,
      # avoiding N+1 COUNT queries in loops.
      def count_columns_in_table(table)
        table.db_design_dynamic_columns.size
      end

      # Checks if a column is referenced as a foreign key in any (non-deleted) table
      def column_referenced_as_foreign_key?(table_name, column_name)
        # Joins with parent table, filters by foreign key reference and non-deleted tables
        model.joins(:db_design_dynamic_table)
            .where(
              foreign_table_name: table_name,
              foreign_column_name: column_name,
              db_design_dynamic_tables: { deleted_at: nil }
            )
            .exists?
      end

      def all_foreign_keys_with_tables
        model.joins(:db_design_dynamic_table)
             .where(is_foreign_key: true, db_design_dynamic_tables: { deleted_at: nil })
      end
    end
  end
end
