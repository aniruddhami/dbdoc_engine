# Dashbord controller
module DbdocEngine
  class Admin::DashboardController < Admin::BaseController
    def index
      @groups_count = AdminDashboardQueries.groups_count
      @tables_count = AdminDashboardQueries.tables_count
      @columns_count = AdminDashboardQueries.columns_count

      # Get last 10 changes (no pagination)
      @changelogs = AdminDashboardQueries.filtered_changelogs(params).limit(10)

      # Prepare detailed chart data
      @chart_data = AdminDashboardQueries.prepare_chart_data(@changelogs)
    end
  end
end
