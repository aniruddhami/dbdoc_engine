# app/queries/admin_dashboard_queries.rb

# Service class for handling admin dashboard statistics and data formatting
module DbdocEngine
  class AdminDashboardQueries
    class << self
      # Get total count of table groups
      # @return [Integer] Number of existing table groups
      def groups_count
        DbDesignTableGroup.count
      end

      # Get total count of dynamic tables
      # @return [Integer] Number of existing tables
      def tables_count
        DbDesignDynamicTable.count
      end

      # Get total count of columns across all tables
      # @return [Integer] Number of existing columns
      def columns_count
        DbDesignDynamicColumn.count
      end

      # Get filtered changelogs for audit history
      # @param params [Hash] Filter parameters:
      #   - :action_type (optional) Filter by specific action type
      # @return [ActiveRecord::Relation] Filtered changelogs ordered by timestamp
      def filtered_changelogs(params)
        scope = DbDesignChangelog.order(change_timestamp: :desc)
        scope = scope.where(action_type: params[:action_type]) if params[:action_type].present?
        scope
      end

      # Format changelog data for chart visualization
      # @param changelogs [Array<DbDesignChangelog>] Collection of changelog records
      # @return [Hash] Structured data for chart rendering with:
      #   - labels: Chart category labels
      #   - datasets: Chart data series with colors and values
      def prepare_chart_data(changelogs)
        # Define entity types for chart categorization
        entities = %w[table_group table column]

        # Extract unique action types from changelogs
        action_types = changelogs.pluck(:action_type).uniq

        # Build datasets for each action type
        datasets = action_types.map do |action|
          {
            label: action.titleize,
            # Count occurrences per entity type for this action
            data: entities.map { |e| changelogs.count { |log| log.action_type == action && log.entity_type == e } },
            # Assign color based on action type
            backgroundColor: case action
                            when 'create' then '#4CAF50' # Green
                            when 'update' then '#FFC107' # Amber
                            when 'delete' then '#F44336' # Red
                            else '#CCCCCC'               # Default gray
                            end
          }
        end

        # Return structured chart data
        {
          labels: %w[Groups Tables Columns], # X-axis labels
          datasets: datasets                 # Data series collection
        }
      end
    end
  end
end
