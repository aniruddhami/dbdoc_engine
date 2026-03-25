require_relative "lib/dbdoc_engine/version"

Gem::Specification.new do |spec|
  spec.name        = "dbdoc_engine"
  spec.version     = DbdocEngine::VERSION
  spec.authors       = ['Aniruddha Mirajkar']
  spec.email         = ['mirajkaraniruddha@gmail.com']
  spec.homepage    = "https://github.com/aniruddhami/dbdoc_engine"
  spec.summary     = "Rails engine for database design documentation"
  spec.description = "A mountable Rails engine that provides a full-featured web interface for documenting database schemas — tables, columns, relationships, constraints, change tracking, ER diagrams, Excel export, and i18n support (EN/JA)."
  spec.license     = "MIT"

  spec.required_ruby_version = ">= 3.0.0"

  spec.metadata["homepage_uri"]    = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"]   = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib,public}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 7.0.0", "< 9.0"
  spec.add_dependency "propshaft"
  spec.add_dependency "importmap-rails"
  spec.add_dependency "turbo-rails"
  spec.add_dependency "stimulus-rails"
  spec.add_dependency "caxlsx"
  spec.add_dependency "caxlsx_rails"
  spec.add_dependency "rubyzip", ">= 1.2.1"
  spec.add_dependency "i18n"
  spec.add_dependency "inline_svg"
  spec.add_dependency "kaminari"
  spec.add_dependency "bcrypt", "~> 3.1.7"
end
