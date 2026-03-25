# Controller for managing dynamic tables
module DbdocEngine
  class Admin::DbDesignDynamicTablesController < Admin::BaseController
    before_action :require_admin, only: %i[new create edit update destroy]
    before_action :require_superadmin, only: [ :deleted_tables ]
    before_action :set_table, only: %i[edit update destroy restore permanent_destroy]
    before_action :load_groups, only: %i[index deleted_tables]

    # Displays all dynamic tables with filters and pagination
    def index
      @tables = DbdocEngine::DbDesignDynamicTableQueries.all_tables_ordered_by_group
      load_filtered_tables(params[:page])
      @total_table_count = DbdocEngine::DbDesignDynamicTableQueries.count_all_tables
    end

    # Displays deleted tables with filters and pagination
    def deleted_tables
      @tables = DbdocEngine::DbDesignDynamicTableQueries.all_deleted_tables_with_columns_and_groups
      load_filtered_tables(params[:page])
      @total_table_count = DbdocEngine::DbDesignDynamicTableQueries.count_all_deleted_tables
    end

    def show_table_info
      @table = DbdocEngine::DbDesignDynamicTableQueries.find_table_with_columns_and_group(params[:id])
      @total_columns_count = @table.db_design_dynamic_columns.size
      @columns = @table.db_design_dynamic_columns.order(is_primary_key: :desc, column_name: :asc).page(params[:page]).per(10)
      table_name = @table.table_name
      @recent_changelogs = DbdocEngine::DbDesignChangelog.where(
        (DbdocEngine::DbDesignChangelog.arel_table[:entity_type].eq("table")
          .and(DbdocEngine::DbDesignChangelog.arel_table[:entity_name].eq(table_name)))
        .or(
          DbdocEngine::DbDesignChangelog.arel_table[:entity_type].eq("column")
          .and(DbdocEngine::DbDesignChangelog.arel_table[:entity_name].matches("#{table_name}.%"))
        )
      ).order(change_timestamp: :desc).limit(10)
    end

    # Initializes a new table with associated columns
    def new
      @table = DbDesignDynamicTable.new
      @table.db_design_dynamic_columns.build
      load_other_tables
    end

    # Creates a new dynamic table using the service layer
    def create
      DbDesignDynamicTableHandlerService.new(self, table_params).create
    end

    # Edits an existing dynamic table
    def edit
      @other_tables = DbdocEngine::DbDesignDynamicTableQueries.find_all_except(@table.id)
    end

    # Updates an existing dynamic table using the service layer
    def update
      DbDesignDynamicTableHandlerService.new(self, table_params, @table).update
    end

    # Deletes a table (soft delete)
    def destroy
      handle_table_action(:soft_delete, @table.table_name, I18n.t("dbdoc.table_deletion"),
                          admin_db_design_dynamic_tables_path)
    end

    # Permanently deletes a table
    def permanent_destroy
      handle_table_action(:permanent_destroy, @table.table_name, I18n.t("dbdoc.table_permanent_deletion"),
                          deleted_tables_admin_db_design_dynamic_tables_path)
    end

    # Restores a soft-deleted table
    def restore
      handle_table_action(:restore, @table.table_name, I18n.t("dbdoc.table_restore"),
                          deleted_tables_admin_db_design_dynamic_tables_path)
    end

    # Renders additional column fields dynamically
    def render_column_fields
      @index = params[:index] || Time.now.to_i
      @column = DbDesignDynamicColumn.new
      current_table_id = params[:table_id]
      @other_tables = if current_table_id
                        DbdocEngine::DbDesignDynamicTableQueries.find_all_except(current_table_id)
      else
                        DbdocEngine::DbDesignDynamicTableQueries.all_tables_with_columns_and_groups
      end

      render partial: "column_fields", locals: { f: fields_for_column(@column, @index),
                                                table: @table,
                                                other_tables: @other_tables }
    end

    # Checks if a column is referenced in other tables
    def check_column_dependency
      table = DbdocEngine::DbDesignDynamicTableQueries.find_table_with_deleted(params[:table_id])
      is_referenced = DbdocEngine::DbDesignDynamicTableQueries.check_column_is_referenced(
        table.table_name,
        params[:column_name],
        only_active: true
      )

      render json: { is_referenced: is_referenced }
    end

    # Fetches columns of a table in JSON format
    def columns
      table = DbdocEngine::DbDesignDynamicTableQueries.find_by_table_name(params[:table_name])
      render json: table ? table.db_design_dynamic_columns.select(:id, :column_name) : []
    end

    # Exports table data to Excel
    def export_to_excel
      DbDesignDynamicTableExportService.new(params, self).export_single
    end

    # Exports all tables data to Excel
    def export_all_to_excel
      DbDesignDynamicTableExportService.new(params, self).export_all
    end

    private

    # Loads and filters tables with pagination
    def load_filtered_tables(page)
      @tables = TableFilterService.new(@tables, params).filter
      @total_group_count = DbdocEngine::DbDesignTableGroupQueries.count_all_groups
      @tables = @tables.page(page).per(10)
    end

    # Handles table actions (delete, restore, etc.)
    def handle_table_action(action, table_name, action_description, redirect_path)
      service = TableManagementService.new(@table)
      result = service.send(action)

      if result[:success]
        success_flash(I18n.t("dbdoc.success.table_action", table_name: table_name, action_description: action_description))
      else
        error_flash(result[:errors].first)
      end
      redirect_to redirect_path
    end

    # Sets success flash message
    def success_flash(message)
      flash[:notice] = "✅ #{message}"
    end

    # Sets error flash message
    def error_flash(message)
      flash[:alert] = "❌ #{message}"
    end

    # Loads table groups for filtering
    def load_groups
      @groups = DbdocEngine::DbDesignTableGroupQueries.select_all_groups
    end

    # Loads other tables for references
    def load_other_tables
      @other_tables = DbdocEngine::DbDesignDynamicTableQueries.all_tables_with_columns_and_groups
    end

    # Handles error processing
    def handle_errors(table, result)
      error_handler = ErrorHandlerService.new(table, result)
      error_handler.process_errors
    end

    # Finds a table, including soft-deleted ones
    def set_table
      @table = DbdocEngine::DbDesignDynamicTableQueries.find_table_with_deleted(params[:id])
    end

    # Strong parameters for dynamic table creation
    def table_params
      params.require(:db_design_dynamic_table).permit(
        :table_name, :physical_table_name, :db_design_table_group_id, :description, :created_by, :updated_by,
        db_design_dynamic_columns_attributes: %i[
          id column_name physical_column_name data_type length decimal_precision
          is_primary_key is_foreign_key foreign_table_name foreign_column_name relationship_type
          is_candidate_key is_unique_key is_indexed not_null default_value sample_value
          description created_by _destroy
        ]
      )
    end

    # Generates form fields for columns
    def fields_for_column(column, index)
      ActionView::Helpers::FormBuilder.new(
        "db_design_dynamic_table[db_design_dynamic_columns_attributes][#{index}]",
        column,
        view_context,
        {}
      )
    end
  end
end
