# Service for filtering table queries based on group and search parameters
module DbdocEngine
class TableFilterService
  attr_reader :tables, :params

  # Initialize with a base tables relation and filtering params
  def initialize(tables, params)
    @tables = tables
    @params = params
  end

  # Apply all filters and return the filtered tables relation
  def filter
    @tables = apply_group_filter      # Filter by group if param present
    @tables = apply_search            # Filter by search if param present
    tables                            # Return the final filtered relation
  end

  private

  # Filter tables by group if group_filter param is present
  def apply_group_filter
    return tables unless params[:group_filter].present?

    DbdocEngine::DbDesignDynamicTableQueries.filter_by_group(tables, params[:group_filter])
  end

  # Filter tables by search term if search param is present
  def apply_search
    return tables unless params[:search].present?

    DbdocEngine::DbDesignDynamicTableQueries.search_tables(tables, params[:search])
  end
end
end
