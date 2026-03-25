module DbdocEngine
  class SchemaRbParserService
    RAILS_TYPE_MAP = {
      "string" => "varchar",
      "text" => "text",
      "integer" => "integer",
      "bigint" => "bigint",
      "float" => "float",
      "decimal" => "decimal",
      "boolean" => "boolean",
      "datetime" => "datetime",
      "date" => "date",
      "time" => "time",
      "binary" => "binary",
      "json" => "json",
      "jsonb" => "jsonb",
      "uuid" => "uuid",
      "inet" => "inet",
      "cidr" => "cidr",
      "macaddr" => "macaddr",
      "hstore" => "hstore",
      "serial" => "serial",
      "tsrange" => "tsrange",
      "daterange" => "daterange",
      "int4range" => "int4range",
      "int8range" => "int8range",
      "numrange" => "numrange",
      "point" => "point",
      "line" => "line",
      "circle" => "circle",
      "polygon" => "polygon",
      "xml" => "xml",
      "money" => "money",
      "virtual" => "virtual"
    }.freeze

    TIMESTAMP_COLUMNS = %w[created_at updated_at].freeze

    def initialize(schema_content)
      @schema_content = schema_content
      @tables = []
      @foreign_keys = []
      @standalone_indexes = []
    end

    def parse
      extract_tables
      extract_standalone_foreign_keys
      extract_standalone_indexes
      apply_foreign_keys_to_columns
      apply_standalone_indexes

      { tables: @tables, foreign_keys: @foreign_keys }
    end

    private

    def extract_tables
      @schema_content.scan(/create_table\s+["'](\w+)["'].*?do\s*\|(\w+)\|(.*?)^\s*end/m).each do |match|
        table_name = match[0]
        block_var = match[1]
        block_body = match[2]

        columns = []
        indexes = []

        block_body.each_line do |line|
          line = line.strip
          next if line.empty? || line.start_with?("#")

          if line.match?(/\A#{Regexp.escape(block_var)}\.index\b/)
            indexes << parse_inline_index(line, block_var)
          elsif line.match?(/\A#{Regexp.escape(block_var)}\.timestamps\b/)
            columns.concat(build_timestamp_columns(line))
          elsif line.match?(/\A#{Regexp.escape(block_var)}\.(references|belongs_to)\b/)
            columns << parse_reference_column(line, block_var)
          elsif line.match?(/\A#{Regexp.escape(block_var)}\.(\w+)\s/)
            col = parse_column(line, block_var)
            columns << col if col
          end
        end

        @tables << {
          table_name: table_name,
          columns: columns,
          indexes: indexes
        }
      end
    end

    def parse_column(line, block_var)
      match = line.match(/\A#{Regexp.escape(block_var)}\.(\w+)\s+["'](\w+)["'](.*)/)
      return nil unless match

      rails_type = match[1]
      column_name = match[2]
      options_str = match[3]

      return nil unless RAILS_TYPE_MAP.key?(rails_type)

      options = parse_options(options_str)

      {
        column_name: column_name,
        data_type: RAILS_TYPE_MAP[rails_type],
        not_null: options[:null] == false,
        default_value: format_default(options[:default]),
        length: options[:limit],
        decimal_precision: options[:precision],
        description: options[:comment],
        is_primary_key: false,
        is_foreign_key: false,
        is_indexed: false,
        is_candidate_key: false,
        is_unique_key: false
      }
    end

    def parse_reference_column(line, block_var)
      match = line.match(/\A#{Regexp.escape(block_var)}\.(references|belongs_to)\s+[:]?["']?(\w+)["']?(.*)/)
      return nil unless match

      ref_name = match[2]
      options_str = match[3]
      options = parse_options(options_str)

      column_name = "#{ref_name}_id"
      foreign_table = options[:to_table] || ref_name.pluralize

      col = {
        column_name: column_name,
        data_type: "bigint",
        not_null: options[:null] == false,
        default_value: nil,
        length: nil,
        decimal_precision: nil,
        description: options[:comment],
        is_primary_key: false,
        is_foreign_key: !!options[:foreign_key],
        foreign_table_name: options[:foreign_key] ? foreign_table : nil,
        foreign_column_name: options[:foreign_key] ? "id" : nil,
        is_indexed: true,
        is_candidate_key: false,
        is_unique_key: false
      }

      if options[:foreign_key].is_a?(Hash) && options[:foreign_key][:to_table]
        col[:foreign_table_name] = options[:foreign_key][:to_table].to_s
      end

      col
    end

    def build_timestamp_columns(line)
      options = parse_options(line.sub(/\A\w+\.timestamps/, ""))
      is_not_null = options[:null] == false

      TIMESTAMP_COLUMNS.map do |col_name|
        {
          column_name: col_name,
          data_type: "datetime",
          not_null: is_not_null,
          default_value: nil,
          length: nil,
          decimal_precision: nil,
          description: nil,
          is_primary_key: false,
          is_foreign_key: false,
          is_indexed: false,
          is_candidate_key: false,
          is_unique_key: false
        }
      end
    end

    def parse_inline_index(line, block_var)
      cols_match = line.match(/\A#{Regexp.escape(block_var)}\.index\s+\[([^\]]+)\](.*)/) ||
                   line.match(/\A#{Regexp.escape(block_var)}\.index\s+["'](\w+)["'](.*)/)

      return nil unless cols_match

      raw_cols = cols_match[1]
      options_str = cols_match[2]

      columns = if raw_cols.include?(",")
                  raw_cols.scan(/["'](\w+)["']/).flatten
                else
                  [raw_cols.delete("'\"").strip]
                end

      options = parse_options(options_str)

      {
        columns: columns,
        unique: options[:unique] == true,
        name: options[:name]
      }
    end

    def extract_standalone_foreign_keys
      @schema_content.scan(/add_foreign_key\s+["'](\w+)["']\s*,\s*["'](\w+)["'](.*)/).each do |match|
        from_table = match[0]
        to_table = match[1]
        options_str = match[2]
        options = parse_options(options_str)
        column = options[:column] || "#{to_table.singularize}_id"

        @foreign_keys << {
          from_table: from_table,
          to_table: to_table,
          column: column.to_s,
          primary_key: (options[:primary_key] || "id").to_s
        }
      end
    end

    def extract_standalone_indexes
      @schema_content.scan(/^\s*add_index\s+[:"'](\w+)["']?\s*,\s*(.+)/).each do |match|
        table_name = match[0]
        rest = match[1]

        cols_match = rest.match(/\[([^\]]+)\](.*)/) || rest.match(/[:"'](\w+)["']?(.*)/)
        next unless cols_match

        raw_cols = cols_match[1]
        options_str = cols_match[2]

        columns = if raw_cols.include?(",")
                    raw_cols.scan(/["']?(\w+)["']?/).flatten
                  else
                    [raw_cols.delete(":'\"").strip]
                  end

        options = parse_options(options_str)

        @standalone_indexes << {
          table_name: table_name,
          columns: columns,
          unique: options[:unique] == true,
          name: options[:name]
        }
      end
    end

    def apply_foreign_keys_to_columns
      @foreign_keys.each do |fk|
        table = @tables.find { |t| t[:table_name] == fk[:from_table] }
        next unless table

        col = table[:columns].find { |c| c[:column_name] == fk[:column] }
        next unless col

        col[:is_foreign_key] = true
        col[:foreign_table_name] = fk[:to_table]
        col[:foreign_column_name] = fk[:primary_key]
      end
    end

    def apply_standalone_indexes
      @standalone_indexes.each do |idx|
        table = @tables.find { |t| t[:table_name] == idx[:table_name] }
        next unless table

        if idx[:columns].size == 1
          col = table[:columns].find { |c| c[:column_name] == idx[:columns].first }
          if col
            col[:is_indexed] = true
            col[:is_unique_key] = true if idx[:unique]
          end
        end

        table[:indexes] << idx
      end
    end

    def parse_options(options_str)
      return {} if options_str.nil? || options_str.strip.empty?

      opts = {}

      opts[:null] = false if options_str.match?(/null:\s*false/)
      opts[:null] = true if options_str.match?(/null:\s*true/)

      opts[:unique] = true if options_str.match?(/unique:\s*true/)

      if (m = options_str.match(/default:\s*("([^"]*)"|'([^']*)'|(\S+?)(?:\s*,|\s*$))/))
        val = m[2] || m[3] || m[4]
        opts[:default] = coerce_default(val)
      end

      if (m = options_str.match(/limit:\s*(\d+)/))
        opts[:limit] = m[1].to_i
      end

      if (m = options_str.match(/precision:\s*(\d+)/))
        opts[:precision] = m[1].to_i
      end

      if (m = options_str.match(/comment:\s*["']([^"']+)["']/))
        opts[:comment] = m[1]
      end

      if (m = options_str.match(/name:\s*["']([^"']+)["']/))
        opts[:name] = m[1]
      end

      opts[:foreign_key] = true if options_str.match?(/foreign_key:\s*true/)

      if (m = options_str.match(/foreign_key:\s*\{([^}]+)\}/))
        fk_opts = {}
        fk_opts[:to_table] = m[1].match(/to_table:\s*[:"'](\w+)/)[1] if m[1].match?(/to_table:/)
        opts[:foreign_key] = fk_opts
      end

      if (m = options_str.match(/column:\s*[:"'](\w+)/))
        opts[:column] = m[1]
      end

      if (m = options_str.match(/primary_key:\s*[:"'](\w+)/))
        opts[:primary_key] = m[1]
      end

      opts
    end

    def coerce_default(val)
      return nil if val.nil?
      return val.to_s if val.is_a?(String)

      val.to_s
    end

    def format_default(val)
      return nil if val.nil?

      val.to_s
    end
  end
end
