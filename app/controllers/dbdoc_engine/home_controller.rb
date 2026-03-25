# Controller for user-facing pages (public area)
module DbdocEngine
  class HomeController < ApplicationController
    # Use the 'header' layout for all actions in this controller
    layout 'dbdoc_engine/header'

    # Require user authentication before any action
    before_action :require_authentication

    # Home page/dashboard
    def index
      # Get total table count
      @table_count = DbdocEngine::DbDesignDynamicTableQueries.count_all_tables
      # Get total column count
      @field_count = DbDesignDynamicColumn.count
      # Get all groups with their tables and columns
      @groups = DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
    end

    # Show details for a specific group
    def group_details
      # Find the group with its tables and columns by ID
      @group = DbdocEngine::DbDesignTableGroupQueries.find_group_with_tables_and_columns(params[:id])

      if @group.nil?
        # If group not found, redirect with alert
        flash[:alert] = 'Table group deleted or does not exist.'
        redirect_to root_path
      else
        # Get table count for this group
        @tables_count = DbdocEngine::DbDesignDynamicTableQueries.count_tables_in_group(@group)
        # Get all groups for sidebar/nav display
        @groups = DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
      end
    end

    # Show details for a specific table
    def table_details
      # Find the table with its columns and group by ID
      @table = DbdocEngine::DbDesignDynamicTableQueries.find_table_with_columns_and_group(params[:id])

      if @table.nil?
        # If table not found, redirect with alert
        flash[:alert] = '❌ Table deleted or does not exist.'
        redirect_to root_path
      else
        @columns_count = @table.db_design_dynamic_columns.size
        # Get the group this table belongs to
        @group = @table.db_design_table_group
        # Get all groups for sidebar/nav display
        @groups = DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
      end
    end

    # Show paginated changelogs with optional filters
    def changelogs
      # Get filtered changelogs based on params
      @changelogs = DbdocEngine::DbDesignChangelogQueries.filtered_changelogs(params)
      # Paginate changelogs (7 per page)
      @changelogs = @changelogs.page(params[:page]).per(7)
      # Get all groups for sidebar/nav display
      @groups = DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
    end

    # Show details for a specific changelog entry
    def changelog_details
      # Find the changelog entry by ID
      @changelog = DbdocEngine::DbDesignChangelogQueries.find_changelog(params[:id])
      if @changelog.nil?
        # If not found, redirect with alert
        flash[:alert] = 'Changelog entry not found.'
        redirect_to changelogs_path
      else
        # Get all groups for sidebar/nav display
        @groups = DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
      end
    end
  end
end
