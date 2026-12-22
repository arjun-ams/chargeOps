Rails.application.routes.draw do
  resource :session, only: %i[ new create destroy ]

  # A form that shows errors leaves these addresses in the bar; opening them again must work.
  get "sites/:site_id/chargers", to: redirect("/sites/%{site_id}/chargers/new")
  get "chargers/:charger_id/password", to: redirect("/chargers/%{charger_id}")

  resources :sites, except: :destroy do
    resources :chargers, only: %i[ new create ]
  end
  resources :chargers, only: %i[ index show edit update ] do
    resources :connectors, only: :create
    resources :commands, only: :create
    resource :password, only: :create, controller: "charger_passwords"
  end
  resources :customers, except: :destroy do
    resources :id_tags, only: :create
  end
  resources :id_tags, only: :update
  resources :audit_logs, only: :index
  resources :charging_sessions, only: %i[ index show ] do
    resource :review, only: :create, controller: "session_reviews"
  end
  resources :alerts, only: :index do
    resource :acknowledgement, only: :create, controller: "alert_acknowledgements"
    resource :explanation, only: :create, controller: "alert_explanations"
  end
  resources :alert_reads, only: :create
  resource :ask, only: %i[ show create destroy ], controller: "morbis"
  resources :pending_actions, only: [] do
    resource :approval, only: :create, controller: "action_approvals"
    resource :decline, only: :create, controller: "action_declines"
  end
  resources :api_tokens, only: %i[ index create destroy ]
  post "mcp", to: "mcp#create"
  # The server keeps no sessions, so there is no stream to open or close.
  match "mcp", to: ->(_) { [ 405, { "allow" => "POST" }, [] ] }, via: %i[ get delete ]

  get "up" => "rails/health#show", as: :rails_health_check

  root "pages#home"
end
