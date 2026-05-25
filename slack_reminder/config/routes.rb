Rails.application.routes.draw do
  require 'sidekiq/web'
  mount Sidekiq::Web => '/sidekiq'
  post '/slack/callback', to: 'slack#callback'
  post '/slack/receive',  to: 'slack#receive'

  get  "login",   to: "sessions#new"
  post "login",   to: "sessions#create"
  delete "logout", to: "sessions#destroy"
  get  "setting", to: "setting#edit"
  post "setting", to: "setting#update"

  root "reminds#index"
  resources :users
  resources :reminds do
    get    :calendar,          on: :collection
    post   :copy,              on: :member
    delete :bulk_destroy_past, on: :collection
  end
  resources :groups
  resources :holidays, only: [:index]
end
