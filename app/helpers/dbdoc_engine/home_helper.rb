# This module provides helper methods for the home view.
# It includes methods for formatting action badges, entity types, table row styles, and array counts.
module DbdocEngine
  module HomeHelper
    # Returns a badge element with appropriate styling based on the action type.
    def format_action_badge(action_type)
      badge_classes = 'inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium'

      case action_type
      when 'create'
        content_tag(:span, 'Create', class: "#{badge_classes} bg-green-100 text-green-800")
      when 'update'
        content_tag(:span, 'Update', class: "#{badge_classes} bg-blue-100 text-blue-800")
      when 'delete'
        content_tag(:span, 'Delete', class: "#{badge_classes} bg-red-100 text-red-800")
      else
        content_tag(:span, action_type.capitalize, class: "#{badge_classes} bg-gray-100 text-gray-800")
      end
    end

    # Formats the entity type into a human-readable format.
    def format_entity_type(entity_type)
      case entity_type
      when 'table_group'
        'Table Group'
      when 'table'
        'Table'
      when 'column'
        'Column'
      else
        entity_type.capitalize
      end
    end

    # Uses .size to leverage eager-loaded associations when available
    def column_count(table)
      table.db_design_dynamic_columns.size
    end

    # Converts a hex color (e.g., "#829ED4") to an RGBA string with transparency
    def hex_to_rgba(hex_color, alpha = 0.3)
      rgb_values = hex_color.delete('#').scan(/../).map { |component| component.to_i(16) }
      "rgba(#{rgb_values.join(', ')}, #{alpha})"
    end

    # Returns the total count of dynamic columns
    def dynamic_column_count
      AdminDashboardQueries.columns_count
    end

    # Returns the total count of dynamic tables
    def dynamic_table_count
      AdminDashboardQueries.tables_count
    end

    # Returns the total count of changelog entries
    def changelog_count
      DbdocEngine::DbDesignChangelogQueries.filtered_changelogs.count
    end

    # Fetches all table groups with their associated dynamic tables
    def fetch_table_groups
      DbdocEngine::DbDesignTableGroupQueries.all_groups_with_tables_and_columns
    end

    def group_badge_style(group)
      rgba_color = hex_to_rgba(group.group_color)
      "background-color: #{rgba_color}; color: #{group.group_color};"
    end

    def table_column_count(table)
      table.db_design_dynamic_columns.size
    end
  end
end
