Rails.application.routes.draw do
  # resources generates RESTful routes automatically. "only:" limits to
  # the four actions we actually need — no edit, destroy, or index.
  #
  # What this generates:
  #   GET  /games/new      → games#new     (show the "start game" page)
  #   POST /games          → games#create  (create a new game row in the DB)
  #   GET  /games/:id      → games#show    (show the board + guess form)
  #   PATCH /games/:id     → games#update  (submit a guess)
  resources :games, only: [:new, :create, :show, :update]

  # root means: when someone visits "/", send them to games#new.
  root to: "games#new"

  get "up" => "rails/health#show", as: :rails_health_check
end
