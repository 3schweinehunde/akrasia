defmodule AkrasiaWeb.Router do
  use AkrasiaWeb, :router

  import Backpex.Router
  import AkrasiaWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {AkrasiaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug AkrasiaWeb.ContentSecurityPolicy
    plug :fetch_current_scope_for_user
    # after the scope: the user's language setting comes first (#28)
    plug AkrasiaWeb.Locale
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", AkrasiaWeb do
    pipe_through :browser

    get "/", PageController, :home
    # own routes instead of /page/:template (#45)
    get "/imprint", PageController, :imprint
    get "/privacy", PageController, :privacy
    # the EN/DE switcher in the navbar (#80)
    post "/locale", LocaleController, :update
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:akrasia, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: AkrasiaWeb.Telemetry, csp_nonce_assign_key: :csp_nonce
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", AkrasiaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{AkrasiaWeb.UserAuth, :require_authenticated}, AkrasiaWeb.Locale] do
      live "/users/profile", UserLive.Profile, :edit
      live "/users/settings", UserLive.Settings, :edit
      live "/users/settings/confirm-email/:token", UserLive.Settings, :confirm_email
      live "/diagram", WeighingDiagramLive, :show
      live "/weighings", MyWeighingLive.Index, :index
      live "/weighings/new", MyWeighingLive.Form, :new
      live "/weighings/:id/edit", MyWeighingLive.Form, :edit
    end

    post "/users/update-password", UserSessionController, :update_password
    post "/users/delete-account", UserSessionController, :delete_account
  end

  # Admin pages (Backpex, #46): the plug checks every HTTP request, the
  # on_mount hook every LiveView mount, including live navigation (#5).
  # Admin pages stay English only (#81).
  scope "/admin", AkrasiaWeb do
    pipe_through [:browser, :require_authenticated_user, :require_admin_user]

    backpex_routes()

    # test error for the error mails (#73), button in the admin layout
    post "/exception-notification", Admin.ExceptionNotificationController, :create

    live_session :admin,
      on_mount: [
        {AkrasiaWeb.UserAuth, :require_admin},
        {AkrasiaWeb.Locale, :english},
        Backpex.InitAssigns
      ] do
      live_resources "/users", Admin.UserLive
      live_resources "/weighings", Admin.WeighingLive
    end
  end

  scope "/", AkrasiaWeb do
    pipe_through [:browser]

    live_session :current_user,
      on_mount: [{AkrasiaWeb.UserAuth, :mount_current_scope}, AkrasiaWeb.Locale] do
      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/log-in/:token", UserLive.Confirmation, :new
    end

    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
  end
end
