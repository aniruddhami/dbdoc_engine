# Controller for managing table groups in the admin panel.
# It provides CRUD operations, soft deletion, restoration, and permanent deletion.
module DbdocEngine
  class Admin::DbDesignTableGroupsController < Admin::BaseController
    before_action :require_admin, only: %i[new create edit update destroy]
    before_action :require_superadmin, only: [:deleted_groups]
    before_action :set_table_group, only: %i[edit update destroy restore permanent_destroy]

    # Displays table groups with optional search and deleted items filtering.
    def index
      @search_query = params[:search]
      showing_deleted = params[:show_deleted] == 'true'

      @table_groups = DbdocEngine::DbDesignTableGroupQueries.search_all_groups(@search_query, showing_deleted)
      @table_groups = @table_groups.page(params[:page]).per(10)
      @showing_deleted = showing_deleted
    end

    # Displays only soft-deleted table groups.
    def deleted_groups
      @search_query = params[:search]
      @table_groups = DbdocEngine::DbDesignTableGroupQueries.search_deleted_groups(@search_query)
      @table_groups = @table_groups.page(params[:page]).per(10)
    end

    # Renders form for creating a new table group.
    def new
      @table_group = DbDesignTableGroup.new
    end

    # Creates a new table group.
    def create
      result = TableGroupsService.new(params).create_group

      if result[:success]
        flash[:notice] = result[:message]
        redirect_to admin_db_design_table_groups_path
      else
        flash[:alert] = result[:message]
        @table_group = result[:table_group]
        render :new, status: :unprocessable_entity
      end
    end

    # Renders form for editing an existing table group.
    def edit; end

    # Updates an existing table group.
    def update
      result = TableGroupsService.new(params).update_group(@table_group)

      if result[:success]
        flash[:notice] = result[:message]
        redirect_to admin_db_design_table_groups_path
      else
        flash[:alert] = result[:message]
        render :edit, status: :unprocessable_entity
      end
    end

    # Soft deletes a table group.
    def destroy
      result = TableGroupsService.new(params).delete_group(@table_group)

      if result[:success]
        flash[:notice] = result[:message]
      else
        flash[:alert] = result[:errors].join(', ')
      end

      redirect_to admin_db_design_table_groups_path
    end

    # Restores a soft-deleted table group.
    def restore
      result = TableGroupsService.new(params).restore_group(@table_group)

      if result[:success]
        flash[:notice] = result[:message]
      else
        flash[:alert] = result[:errors].join(', ')
      end

      redirect_to deleted_groups_admin_db_design_table_groups_path(show_deleted: true)
    end

    # Permanently deletes a table group.
    def permanent_destroy
      result = TableGroupsService.new(params).permanent_delete_group(@table_group)

      if result[:success]
        flash[:notice] = result[:message]
      else
        flash[:alert] = result[:errors].join(', ')
      end

      redirect_to deleted_groups_admin_db_design_table_groups_path(show_deleted: true)
    end

    private

    # Finds the table group, including soft-deleted ones.
    def set_table_group
      @table_group = DbdocEngine::DbDesignTableGroupQueries.find_with_deleted(params[:id])
    end
  end
end
