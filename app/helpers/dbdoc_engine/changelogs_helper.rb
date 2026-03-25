# app/helpers/changelogs_helper.rb
# Provides helper methods for changelog-related views and forms
module DbdocEngine
  module ChangelogsHelper
    # Returns an array of options for the entity type select dropdown
    # Used for filtering changelogs by entity type
    def entity_type_options
      [
        ['All Types', ''], # Option to show all entity types
        ['Table Group', 'table_group'],
        ['Table', 'table'],
        ['Column', 'column']
      ]
    end

    # Returns an array of options for the action type select dropdown
    # Used for filtering changelogs by action type
    def action_type_options
      [
        ['All Actions', ''], # Option to show all action types
        ['Create', 'create'],
        ['Update', 'update'],
        ['Delete', 'delete']
      ]
    end
  end
end
