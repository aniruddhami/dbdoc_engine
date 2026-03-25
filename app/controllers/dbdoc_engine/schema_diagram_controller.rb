# app/controllers/dbdoc_engine/schema_diagram_controller.rb
module DbdocEngine
  class SchemaDiagramController < ApplicationController
    layout "dbdoc_engine/header"

    # Skip CSRF protection for the data endpoint to allow AJAX calls
    skip_before_action :verify_authenticity_token, only: [ :data ]

    def index
      @groups = DbdocEngine::DbDesignTableGroupQueries.groups_with_tables_having_columns

      @foreign_keys = DbdocEngine::DbDesignDynamicColumnQueries.all_foreign_keys_with_tables
    end

    def data
      @tables = DbDesignDynamicTableQueries.active_tables_with_columns
                  .includes(:db_design_dynamic_columns, :db_design_table_group)

      @foreign_keys = DbdocEngine::DbDesignDynamicColumnQueries.all_foreign_keys_with_tables
                        .includes(db_design_dynamic_table: :db_design_dynamic_columns)
      @existing_table_names = DbDesignDynamicTable.where(deleted_at: nil).pluck(:table_name).to_set

      dot_code = generate_graphviz_dot(@tables)
      svg = render_graphviz_svg(dot_code)

      selected_group_id = params[:group_id].presence if params[:group_id] != "all"
      @group_colors = {}

      @tables.each do |table|
        group_color = table.db_design_table_group&.group_color || "#cccccc"
        if selected_group_id.nil? || table.db_design_table_group_id.to_s == selected_group_id
          @group_colors[table.table_name] = group_color
        else
          @group_colors[table.table_name] = "#808080"
        end
      end

      @column_data = generate_column_data(@tables)
      @relationship_data = generate_relationship_data

      respond_to do |format|
        format.json do
          render json: {
            diagram_svg: svg,
            group_colors: @group_colors,
            column_data: @column_data,
            relationship_data: @relationship_data
          }
        end
      end
    end

    def render_graphviz_svg(dot_code)
      require "open3"
      svg = nil
      Open3.popen3("dot -Tsvg") do |stdin, stdout, stderr, wait_thr|
        stdin.puts dot_code
        stdin.close
        svg = stdout.read
        raise "Graphviz error: #{stderr.read}" if wait_thr.value != 0
      end
      svg
    end

    def lighten_color(hex, amount = 0.7)
      r = hex[1..2].to_i(16)
      g = hex[3..4].to_i(16)
      b = hex[5..6].to_i(16)
      r = [ (r + (255 - r) * amount), 255 ].min.round
      g = [ (g + (255 - g) * amount), 255 ].min.round
      b = [ (b + (255 - b) * amount), 255 ].min.round
      "#%02X%02X%02X" % [ r, g, b ]
    end

    private

    def generate_graphviz_dot(tables)
      selected_group_id = params[:group_id].presence if params[:group_id] != "all"

      dot = <<~DOT
        digraph G {
          graph [overlap=false rankdir=LR ratio=auto splines=true fontname="Arial" fontsize=10 compound=true]
          node [fontname="Arial" fontsize=10 shape=plain margin=0]
          edge [fontname="Arial" fontsize=8]
      DOT

      table_colors = {}

      # Generate table nodes
      tables.each do |table|
        group = table.db_design_table_group
        color = if selected_group_id.nil? || table.db_design_table_group_id.to_s == selected_group_id
                  group&.group_color || "#cccccc"
        else
                  "#808080"
        end

        table_colors[table.table_name] = color

        dot << generate_table_node(table, color)
      end

      # Generate edges with better labeling and grouping
      dot << generate_relationship_edges(tables, table_colors)

      dot << "}\n"
      dot
    end

    def generate_table_node(table, color)
      node_content = <<~TABLE
        "#{escape_dot_string(table.table_name)}" [id="#{escape_dot_string(table.table_name)}" label=<
          <table border="1" cellborder="0" cellspacing="0" cellpadding="8" COLOR="#{color}">
            <tr>
              <td bgcolor="#{color}" port="header" colspan="2" align="center">
                <font point-size="12" color="white"><b>#{escape_html(table.table_name)}</b></font>
              </td>
            </tr>
      TABLE

      table.db_design_dynamic_columns.each_with_index do |column, i|
        port_name = "port_#{i}"
        attributes = []
        attributes << "🔑" if column.is_primary_key
        attributes << "🔗" if column.is_foreign_key
        attributes << "NN" if column.not_null

        node_content << <<~COLUMN
          <tr>
            <td port="#{port_name}" align="left">
              #{escape_html(column.column_name)} #{attributes.join(' ')}
            </td>
            <td align="right">
              <i>#{escape_html(column.data_type)}</i>
            </td>
          </tr>
        COLUMN
      end

      node_content << "</table> >];\n"
      node_content
    end

    def generate_relationship_edges(tables, table_colors)
      edges_content = ""

      @foreign_keys.each do |fk|
        next unless @existing_table_names.include?(fk.foreign_table_name)

        source_table = escape_dot_string(fk.foreign_table_name)
        target_table = escape_dot_string(fk.db_design_dynamic_table.table_name)
        target_column_index = fk.db_design_dynamic_table.db_design_dynamic_columns
                                .find_index { |c| c.column_name == fk.column_name }
        next unless target_column_index

        target_port = "port_#{target_column_index}"
        source_port = "header"
        color = table_colors[fk.db_design_dynamic_table.table_name] || "#cccccc"
        edge_attributes = get_edge_attributes(fk.relationship_type)
        edge_id = "edge_#{fk.foreign_table_name}_#{fk.db_design_dynamic_table.table_name}_#{fk.column_name}"
        edge_title = "#{fk.foreign_table_name}:#{fk.foreign_column_name || 'id'}->#{fk.db_design_dynamic_table.table_name}:#{fk.column_name}"
        relationship_label = create_relationship_label(fk)

        edges_content << <<~EDGE
          "#{source_table}":#{source_port} -> "#{target_table}":#{target_port} [
            id="#{escape_dot_string(edge_id)}",
            #{edge_attributes},
            color="#{color}",
            penwidth=1.5,
            label="#{relationship_label}",
            labeltooltip="#{escape_dot_string(edge_title)}",
            tooltip="#{escape_dot_string(edge_title)}"
          ];
        EDGE
      end

      edges_content
    end

    def get_edge_attributes(relationship_type)
      case relationship_type&.to_s
      when "one_to_one"
        "arrowhead=tee, arrowtail=tee, dir=both, style=solid"
      when "one_to_many"
        "arrowhead=crow, arrowtail=tee, dir=both, style=solid"
      when "many_to_one"
        "arrowhead=tee, arrowtail=crow, dir=both, style=solid"
      when "many_to_many"
        "arrowhead=crow, arrowtail=crow, dir=both, style=solid"
      else
        "arrowhead=normal, arrowtail=none, dir=forward, style=solid"
      end
    end

    def create_relationship_label(fk)
      # Create a concise label for the relationship
      case fk.relationship_type&.to_s
      when "one_to_one"
        "1:1"
      when "one_to_many"
        "1:N"
      when "many_to_one"
        "N:1"
      when "many_to_many"
        "N:N"
      else
        fk.foreign_column_name || "ref"
      end
    end

    def escape_dot_string(str)
      return "" if str.nil?
      str.to_s.gsub(/["\\]/, '\\\\\\&')
    end

    def escape_html(str)
      return "" if str.nil?
      str.to_s.gsub(/[&<>"']/, {
        "&" => "&amp;",
        "<" => "&lt;",
        ">" => "&gt;",
        '"' => "&quot;",
        "'" => "&#x27;"
      })
    end

    def generate_column_data(tables)
      column_data = {}

      tables.each do |table|
        column_data[table.table_name] = {}

        table.db_design_dynamic_columns.each do |column|
          column_data[table.table_name][column.column_name] = {
            name: column.column_name,
            data_type: column.data_type.to_s,
            description: column.description || "No description available",
            is_primary_key: column.is_primary_key,
            is_foreign_key: column.is_foreign_key,
            not_null: column.not_null,
            is_unique_key: column.is_unique_key,
            is_candidate_key: column.is_candidate_key,
            is_indexed: column.is_indexed,
            foreign_table_name: column.foreign_table_name,
            foreign_column_name: column.foreign_column_name,
            relationship_type: column.relationship_type
          }
        end
      end

      column_data
    end

    def generate_relationship_data
      relationships = {}

      @foreign_keys.each do |fk|
        next unless @existing_table_names.include?(fk.foreign_table_name)

        edge_id = "edge_#{fk.foreign_table_name}_#{fk.db_design_dynamic_table.table_name}_#{fk.column_name}"

        relationships[edge_id] = {
          id: edge_id,
          source_table: fk.foreign_table_name,
          source_column: fk.foreign_column_name || "id",
          target_table: fk.db_design_dynamic_table.table_name,
          target_column: fk.column_name,
          relationship_type: fk.relationship_type || "many_to_one",
          description: generate_relationship_description(fk)
        }
      end

      relationships
    end

    def generate_relationship_description(fk)
      type_description = case fk.relationship_type&.to_s
      when "one_to_one"
                          "One-to-One"
      when "one_to_many"
                          "One-to-Many"
      when "many_to_one"
                          "Many-to-One"
      when "many_to_many"
                          "Many-to-Many"
      else
                          "Foreign Key"
      end

      "#{type_description} relationship between #{fk.foreign_table_name} and #{fk.db_design_dynamic_table.table_name}"
    end
  end
end
