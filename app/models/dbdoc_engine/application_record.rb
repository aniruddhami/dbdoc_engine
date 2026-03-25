# app/models/dbdoc_engine/application_record.rb
module DbdocEngine
  class ApplicationRecord < ActiveRecord::Base
    self.abstract_class = true
  end
end
