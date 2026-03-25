# app/services/db_design_dynamic_table_export_service.rb
module DbdocEngine
class DbDesignDynamicTableExportService
  def initialize(params, controller)
    @params = params                      # Parameters passed from the controller
    @controller = controller              # Reference to the controller instance
  end

  # Handles export of a single table to Excel
  def export_single
    table = DbdocEngine::DbDesignDynamicTableQueries.find_table_with_deleted(@params[:id])     # Find table by ID (including soft-deleted)
    columns = table.db_design_dynamic_columns                                     # Get all columns for the table

    @controller.instance_variable_set(:@table, table)                             # Set instance variable for table
    @controller.instance_variable_set(:@columns, columns)                         # Set instance variable for columns

    @controller.respond_to do |format|                                            # Prepare Excel response
      format.xlsx do
        filename = "#{table.table_name.parameterize}_details.xlsx"                # Set download filename
        @controller.response.headers["Content-Disposition"] = "attachment; filename=#{filename}"
      end
    end
  end

  # Handles export of all tables to Excel
  def export_all
    tables = DbdocEngine::DbDesignDynamicTableQueries.all_tables_with_columns_and_groups       # Get all tables with columns and groups
    @controller.instance_variable_set(:@tables, tables)                           # Set instance variable for use in view

    @controller.respond_to do |format|                                            # Prepare Excel response
      format.xlsx do
        filename = "all_tables_details_#{Date.today.strftime('%Y%m%d')}.xlsx"     # Set download filename with today's date
        @controller.response.headers["Content-Disposition"] = "attachment; filename=#{filename}"
      end
    end
  end
end
end
