module DbdocEngine
  class SchemaRbImportService
    DEFAULT_GROUP_NAME = "Imported Schema".freeze
    DEFAULT_GROUP_COLOR = "#6c757d".freeze
    SKIP_TABLES = %w[
      ar_internal_metadata
      schema_migrations
      active_storage_blobs
      active_storage_attachments
      active_storage_variant_records
      action_text_rich_texts
      solid_queue_blocked_executions
      solid_queue_claimed_executions
      solid_queue_failed_executions
      solid_queue_jobs
      solid_queue_pauses
      solid_queue_processes
      solid_queue_ready_executions
      solid_queue_recurring_executions
      solid_queue_recurring_tasks
      solid_queue_scheduled_executions
      solid_queue_semaphores
      solid_cache_entries
      solid_cable_messages
    ].freeze

    def initialize(schema_content, imported_by:)
      @schema_content = schema_content
      @imported_by = imported_by
    end

    def import!
      parsed = SchemaRbParserService.new(@schema_content).parse
      tables_data = parsed[:tables].reject { |t| SKIP_TABLES.include?(t[:table_name]) }

      raise "No tables found in the schema file." if tables_data.empty?

      total_columns = 0

      ActiveRecord::Base.transaction do
        clear_existing_data

        suppress_changelog_callbacks do
          group = create_default_group
          total_columns = bulk_import_tables_and_columns(tables_data, group)
        end

        log_import_summary(tables_data.size, total_columns)
      end

      { status: "ok", tables_count: tables_data.size }
    rescue => e
      { status: "error", error: e.message }
    end

    private

    def clear_existing_data
      DbDesignDynamicColumn.unscoped.delete_all
      DbDesignDynamicTable.unscoped.delete_all
      DbDesignTableGroup.unscoped.delete_all
    end

    def create_default_group
      DbDesignTableGroup.create!(
        group_name: DEFAULT_GROUP_NAME,
        group_color: DEFAULT_GROUP_COLOR,
        created_by: @imported_by
      )
    end

    def bulk_import_tables_and_columns(tables_data, group)
      now = Time.current

      table_rows = tables_data.map do |td|
        {
          table_name: td[:table_name],
          physical_table_name: td[:table_name],
          db_design_table_group_id: group.id,
          description: build_table_description(td),
          created_by: @imported_by,
          created_at: now,
          updated_at: now
        }
      end

      DbDesignDynamicTable.insert_all!(table_rows)

      inserted_tables = DbDesignDynamicTable.unscoped
                          .where(db_design_table_group_id: group.id)
                          .pluck(:table_name, :id)
                          .to_h

      column_rows = []

      tables_data.each do |td|
        table_id = inserted_tables[td[:table_name]]
        next unless table_id

        indexed_columns = collect_indexed_columns(td[:indexes])
        unique_columns = collect_unique_columns(td[:indexes])

        (td[:columns] || []).each do |col|
          column_rows << {
            db_design_dynamic_table_id: table_id,
            column_name: col[:column_name],
            physical_column_name: col[:column_name],
            data_type: col[:data_type],
            length: col[:length],
            decimal_precision: col[:decimal_precision],
            is_primary_key: col[:is_primary_key] || false,
            is_foreign_key: col[:is_foreign_key] || false,
            foreign_table_name: col[:foreign_table_name],
            foreign_column_name: col[:foreign_column_name],
            is_candidate_key: col[:is_candidate_key] || false,
            is_unique_key: col[:is_unique_key] || unique_columns.include?(col[:column_name]),
            is_indexed: col[:is_indexed] || indexed_columns.include?(col[:column_name]),
            not_null: col[:not_null] || false,
            default_value: col[:default_value],
            description: col[:description],
            created_by: @imported_by,
            created_at: now,
            updated_at: now
          }
        end
      end

      DbDesignDynamicColumn.insert_all!(column_rows) if column_rows.any?

      column_rows.size
    end

    def collect_indexed_columns(indexes)
      return Set.new if indexes.blank?

      indexes.each_with_object(Set.new) do |idx, set|
        next unless idx && idx[:columns]

        idx[:columns].each { |c| set.add(c) } if idx[:columns].size == 1
      end
    end

    def collect_unique_columns(indexes)
      return Set.new if indexes.blank?

      indexes.select { |idx| idx && idx[:unique] }.each_with_object(Set.new) do |idx, set|
        idx[:columns].each { |c| set.add(c) } if idx[:columns].size == 1
      end
    end

    def suppress_changelog_callbacks
      callbacks_to_skip = [
        [DbDesignTableGroup, :create, :after, :log_creation],
        [DbDesignTableGroup, :update, :after, :log_update],
        [DbDesignTableGroup, :destroy, :before, :log_deletion],
        [DbDesignDynamicTable, :create, :after, :log_creation],
        [DbDesignDynamicTable, :update, :after, :log_update],
        [DbDesignDynamicTable, :destroy, :before, :log_deletion],
        [DbDesignDynamicColumn, :create, :after, :log_creation],
        [DbDesignDynamicColumn, :update, :after, :log_update],
        [DbDesignDynamicColumn, :destroy, :before, :log_deletion]
      ]

      callbacks_to_skip.each { |model, event, timing, method| model.skip_callback(event, timing, method, raise: false) }
      yield
    ensure
      callbacks_to_skip.each { |model, event, timing, method| model.set_callback(event, timing, method) rescue nil }
    end

    def log_import_summary(tables_count, columns_count)
      DbDesignChangelog.create!(
        change_timestamp: Time.current,
        action_type: DbDesignChangelog::ACTION_CREATE,
        entity_type: DbDesignChangelog::ENTITY_TABLE,
        entity_name: "schema_import",
        description: "Imported #{tables_count} tables with #{columns_count} columns from schema.rb",
        changed_by: @imported_by
      )
    end

    def build_table_description(table_data)
      parts = []
      col_count = table_data[:columns]&.size || 0
      idx_count = table_data[:indexes]&.size || 0
      fk_count = table_data[:columns]&.count { |c| c[:is_foreign_key] } || 0

      parts << "#{col_count} columns"
      parts << "#{idx_count} indexes" if idx_count > 0
      parts << "#{fk_count} foreign keys" if fk_count > 0

      "Imported from schema.rb (#{parts.join(', ')})"
    end
  end
end
