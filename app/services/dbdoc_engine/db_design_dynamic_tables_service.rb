# Service for managing dynamic table creation and updates.
# This service handles the creation and updating of dynamic tables,
# including the validation of table and nested column data,
# and ensures that all changes are committed within a transaction.
module DbdocEngine
class DbDesignDynamicTablesService
  def initialize(params)
    @params = params
  end

  # Create new table.
  def create_table
    DbDesignDynamicTableCommands.create_with_columns(@params)
  end

  # Update existing table.
  def update_table(table)
    DbDesignDynamicTableCommands.update_with_columns(table, @params)
  end
end
end
