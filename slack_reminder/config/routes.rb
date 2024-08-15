Rails.application.routes.draw do
  require 'sidekiq/web'
  mount Sidekiq::Web => '/sidekiq'
  post '/slack/callback', to: 'slack#callback'
  post '/slack/receive', to: 'slack#receive'
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "login", to: "sessions#new"
  post "login", to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  get "setting", to: "setting#edit"
  post "setting", to: "setting#update"

  root "reminds#index"
  resources :users
  resources :reminds

  # Defines the root path route ("/")
  # root "posts#index"
end
