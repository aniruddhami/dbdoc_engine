# queries/db_design_dynamic_table_commands.rb

# Service class for handling complex operations related to dynamic tables and their columns
# Uses transactions to ensure atomicity of operations
module DbdocEngine
  class DbDesignDynamicTableCommands
    class << self
      # Creates a new dynamic table with associated columns in a transaction
      # @param params [Hash] Table parameters including nested columns attributes
      # @return [Hash] Result hash with :success status and either the table or errors
      def create_with_columns(params)
        table = DbDesignDynamicTable.new(params)

        # Important: Validate the table OUTSIDE the transaction first
        # This ensures uniqueness validations run before the transaction starts
        unless table.valid?
          return { success: false, errors: collect_errors(table) }
        end

        begin
          # Wrap operations in transaction to ensure all-or-nothing behavior
          ActiveRecord::Base.transaction do
            # Now validate columns too
            if valid_columns?(table)
              table.save!
              return { success: true, table: table }
            end
            # Rollback transaction if validations fail
            raise ActiveRecord::Rollback
          end
        rescue ActiveRecord::RecordInvalid
          # This would catch any exceptions if save! fails
        end

        # Return failure status with collected errors
        { success: false, errors: collect_errors(table) }
      end

      # Updates an existing dynamic table and its columns in a transaction
      # @param table [DbDesignDynamicTable] Existing table to update
      # @param params [Hash] New parameters including nested columns attributes
      # @return [Hash] Result hash with :success status and either the table or errors
      def update_with_columns(table, params)
        table.assign_attributes(params)

        # Validate table outside transaction first
        unless table.valid?
          return { success: false, errors: collect_errors(table) }
        end

        # Transaction block for atomic updates
        ActiveRecord::Base.transaction do
          # Now validate columns
          if valid_columns?(table)
            table.save!
            return { success: true, table: table }
          end

          # Collect errors and rollback if validations fail
          raise ActiveRecord::Rollback
        end

        # Return failure status with collected errors
        { success: false, errors: collect_errors(table) }
      end

      private

      # Validates table attributes
      # @param table [DbDesignDynamicTable] Table instance to validate
      # @return [Boolean] Validation status
      def valid_table?(table)
        table.valid?
      end

      # Validates all associated columns
      # @param table [DbDesignDynamicTable] Table instance with columns to validate
      # @return [Boolean] Overall validation status of all columns
      def valid_columns?(table)
        table.db_design_dynamic_columns.all?(&:valid?)
      end

      # Aggregates validation errors from table and columns into a single hash
      # @param table [DbDesignDynamicTable] Table instance with errors
      # @return [Hash] Structured error messages with keys indicating error sources
      def collect_errors(table)
        errors = {}

        # Collect table-level errors
        table.errors.each do |error|
          errors[error.attribute] = error.message
        end

        # Collect column errors with indexed keys to prevent overwrites
        table.db_design_dynamic_columns.each_with_index do |col, idx|
          col.errors.each do |error|
            # Format: "column_0_columnname" for first column's name error
            errors["column#{idx}_#{error.attribute}"] = error.message
          end
        end

        errors
      end
    end
  end
end
