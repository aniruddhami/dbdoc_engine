# queries/db_design_changelog_queries.rb

# Query class handling database operations for change logs
module DbdocEngine
  class DbDesignChangelogQueries
    class << self
      # Fetch filtered changelogs based on provided parameters
      # @param params [Hash] Filter parameters including:
      #   - entity_type: Filter by entity type (table_group/table/column)
      #   - entity_name: Partial match for entity name
      #   - action_type: Filter by action type (create/update/delete)
      #   - date_from: Start date filter
      #   - date_to: End date filter
      # @return [ActiveRecord::Relation] Filtered and ordered changelogs
      def filtered_changelogs(params = {})
        scope = DbDesignChangelog.all

        scope = scope.where(entity_type: params[:entity_type]) if params[:entity_type].present?
        scope = scope.where('entity_name ILIKE ?', "%#{params[:entity_name]}%") if params[:entity_name].present?
        scope = scope.where(action_type: params[:action_type]) if params[:action_type].present?

        if params[:date_from].present? && params[:date_to].present?
          from_date = Date.parse(params[:date_from]).beginning_of_day
          to_date = Date.parse(params[:date_to]).end_of_day
          scope = scope.where(change_timestamp: from_date..to_date)
        end

        scope.order(change_timestamp: :desc)
      end

      # Find a specific changelog entry by ID
      # @param id [Integer] Changelog ID to find
      # @return [DbDesignChangelog, nil] Found changelog or nil
      def find_changelog(id)
        DbDesignChangelog.find_by(id: id)
      end

      # Create a new changelog entry with audit information
      # @param action_type [String] Type of action performed
      # @param entity_type [String] Type of entity affected
      # @param entity_name [String] Name of the affected entity
      # @param description [String] Human-readable change description
      # @param changed_by [String] Identifier of who made the change
      # @param previous_values [Hash] Optional previous state values
      # @param new_values [Hash] Optional new state values
      # @return [DbDesignChangelog] Newly created changelog record
      def log_change(action_type, entity_type, entity_name, description, changed_by, previous_values = nil, new_values = nil)
        DbDesignChangelog.create!(
          change_timestamp: Time.current,
          action_type: action_type,
          entity_type: entity_type,
          entity_name: entity_name,
          description: description,
          changed_by: changed_by,
          previous_values: previous_values,
          new_values: new_values
        )
      end

      # Get group name by ID through TableGroupQueries
      # @param id [Integer] Group ID to lookup
      # @return [String, nil] Group name or nil if not found
      def find_group_name(id)
        DbDesignTableGroupQueries.find_group_name(id)
      end
    end
  end
end
