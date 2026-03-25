# Handles create and update operations for DbDesignDynamicTable
module DbdocEngine
  class DbDesignDynamicTableHandlerService
    def initialize(controller_context, table_params, table = nil)
      @controller = controller_context               # Reference to the controller instance
      @table_params = table_params                   # Table parameters from the controller
      @table = table                                 # Existing table object (optional, for update)
    end

    # Handles table creation operation
    def create
      result = service.create_table # Call service to create the table

      if result[:success]
        @controller.flash[:notice] = I18n.t("dbdoc.table_creation") # Success message
        @controller.redirect_to @controller.admin_db_design_dynamic_tables_path # Redirect to the table list
      else
        handle_failure(result, :new) # Handle failure (render 'new' view)
      end
    end

    # Handles table update operation
    def update
      result = service.update_table(@table) # Call service to update the table

      if result[:success]
        @controller.flash[:notice] = I18n.t("dbdoc.table_updation") # Success message
        @controller.redirect_to @controller.admin_db_design_dynamic_tables_path # Redirect to the table list
      else
        handle_failure(result, :edit) # Handle failure (render 'edit' view)
      end
    end

    private

    # Initializes and caches the service object for table operations
    def service
      @service ||= DbDesignDynamicTablesService.new(@table_params) # Instantiate the service with table parameters
    end

    # Handles failure scenario (render the appropriate view with errors)
    def handle_failure(result, render_view)
      @controller.instance_variable_set(:@table, @table || DbDesignDynamicTable.new(@table_params)) # Set table instance
      @controller.send(:load_other_tables) # Load other tables for reference in the view
      @controller.send(:handle_errors, @controller.instance_variable_get(:@table), result) # Handle and display errors
      @controller.render render_view, status: :unprocessable_entity # Render the appropriate view with errors
    end
  end
end
