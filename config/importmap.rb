# dbdoc_engine/config/importmap.rb

pin_all_from DbdocEngine::Engine.root.join("app/javascript/dbdoc_engine"), under: "dbdoc_engine", to: "dbdoc_engine"

pin "bootstrap", to: "bootstrap.min.js", preload: true
pin "@popperjs/core", to: "popper.js", preload: true
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"

pin_all_from DbdocEngine::Engine.root.join("app/javascript/dbdoc_engine/controllers"), under: "dbdoc_engine/controllers"
