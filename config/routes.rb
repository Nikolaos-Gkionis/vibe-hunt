Rails.application.routes.draw do
  resource :session
  resource :registration, only: %i[new create]
  resources :passwords, param: :token

  post "webhooks/polar", to: "polar_webhooks#create"

  get "advertise", to: "advertise#show", as: :advertise

  get "legal", to: "pages#legal", as: :legal
  get "privacy", to: "pages#privacy", as: :privacy
  get "terms", to: "pages#terms", as: :terms
  get "cookies", to: "pages#cookies", as: :cookies
  get "my/submissions", to: "listings#mine", as: :my_submissions

  resources :listings, param: :slug, only: %i[index show new create edit update] do
    member do
      get :submit_main
      patch :update_main
      get :submit_media
      patch :update_media
      get :submit_review
      post :finalize_submission
      get :checkout
      post :simulate_payment
    end
    resource :vote, only: %i[create destroy]
    resources :comments, only: %i[create destroy], param: :id
  end

  get "categories/:format_category", to: "categories#show", as: :category

  get "up" => "rails/health#show", as: :rails_health_check

  root "listings#index"
end
