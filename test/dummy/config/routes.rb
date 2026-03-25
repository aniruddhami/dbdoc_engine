Rails.application.routes.draw do
  mount DbdocEngine::Engine => "/dbdoc"
end
