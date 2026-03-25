# lib/tasks/dbdoc_engine_tasks.rake

namespace :dbdoc_engine do
  namespace :install do
    desc 'Copy seed file from dbdoc_engine to host application'
    task :seeds do
      # Path to the gem's seed file
      source_file = File.join(DbdocEngine::Engine.root, 'db', 'seeds.rb')

      # Path to the host application's seeds directory
      seeds_dir = File.join(Rails.root, 'db')

      # Create destination filename (avoid overwriting existing seeds.rb)
      destination_file = File.join(seeds_dir, 'dbdoc_engine_seeds.rb')

      # Ensure the directory exists
      FileUtils.mkdir_p(seeds_dir)

      # Copy the file
      if File.exist?(source_file)
        FileUtils.cp(source_file, destination_file)
        puts "Copied dbdoc_engine seeds to #{destination_file}"
      else
        puts "No seed file found at #{source_file}"
      end
    end
  end

  namespace :db do
    desc 'Load the seed data from dbdoc_engine'
    task :seed => :environment do
      # Path to the seed file in the host application
      seed_file = File.join(Rails.root, 'db', 'dbdoc_engine_seeds.rb')

      # If the file exists, load it
      if File.exist?(seed_file)
        load(seed_file)
        puts "Loaded dbdoc_engine seed data"
      else
        puts "No seed file found at #{seed_file}. Run 'rake dbdoc_engine:install:seeds' first."
      end
    end
  end
end