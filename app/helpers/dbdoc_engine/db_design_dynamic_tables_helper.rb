# app/helpers/db_design_dynamic_tables_helper.rb
module DbdocEngine
  module DbDesignDynamicTablesHelper
    # Returns a list of options for group filter dropdown
    # @param groups [Array<DbDesignTableGroup>] Collection of table groups
    # @param selected [String, Integer] The currently selected group ID
    # @return [Array] Options array for select dropdown
    def group_filter_options(groups, selected = nil)
      options_for_select(
        [ [ I18n.t("dbdoc.all_groups"), "" ] ] + groups.map { |g| [ g.group_name, g.id ] },
        selected: selected
      )
    end
  end
end
