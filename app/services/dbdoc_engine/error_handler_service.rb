# Service for handling errors in table operations
module DbdocEngine
class ErrorHandlerService
  attr_reader :table, :result, :table_params

  def initialize(table, result, table_params = nil)
    @table = table
    @result = result
    @table_params = table_params
  end

  # Process errors and add them to the appropriate objects
  def process_errors
    return unless result[:errors].present?

    result[:errors].each do |attribute, messages|
      if attribute.to_s.start_with?("db_design_dynamic_columns.")
        handle_column_error(attribute, messages)
      else
        handle_table_error(attribute, messages)
      end
    end
  end

  private

  # Handle errors for specific columns
  def handle_column_error(attribute, messages)
    match = attribute.to_s.match(/db_design_dynamic_columns\.(\d+)/)
    return unless match

    index = match[1].to_i
    return unless table.db_design_dynamic_columns[index]

    table.db_design_dynamic_columns[index].errors.add(:base, messages)
  end

  # Handle errors for the table itself
  def handle_table_error(attribute, messages)
    Array(messages).each { |message| table.errors.add(attribute, message) }
  end
end
end
