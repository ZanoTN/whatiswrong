Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "page#index"

  # Public Markdown version of the API docs, for coding assistants (before docs/api, which would match it too)
  get "docs/api.md", to: "page#api_docs_markdown", as: :api_docs_markdown, format: false, defaults: { format: "md" }
  get "docs/api", to: "page#api_docs", as: :api_docs
  get "confirm_logout", to: "page#confirm_logout", as: :confirm_logout

  resource :session, only: [ :new, :create, :destroy ]
  resource :registration, only: [ :new, :create ]

  resources :apps do
    member do
      put "regenerate_api_key"
      get "confirm_regenerate_api_key"
      get "confirm_destroy"
    end
  end

  resources :settings, only: [ :index ] do
    collection do
      patch "", to: "settings#update"
      patch "password", to: "settings#update_password"
      patch "defaults", to: "settings#update_defaults"
    end
  end

  resources :users, except: [ :show ] do
    member do
      get "confirm_destroy"
    end
  end

  resources :messages, only: [ :show, :index ] do
    collection do
      patch "mark_as_read"
    end
    member do
      patch "mark_as_unread"
    end
  end

  # Delivery log of the notifications
  resources :notification_deliveries, only: [ :index ], path: "notifications/history"

  resources :notifications, only: [ :index, :edit, :update, :new, :create, :destroy ] do
    member do
      get "confirm_delete"
      post "send_test"
    end
  end

  # External API
  put "api/v1/message", to: "external_api#add_message_v1"
end
