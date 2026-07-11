defmodule HoopstackWeb.Router do
  use HoopstackWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {HoopstackWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug OpenApiSpex.Plug.PutApiSpec, module: HoopstackWeb.ApiSpec
  end

  scope "/", HoopstackWeb do
    pipe_through :browser

    get "/login", SessionController, :new
    post "/login", SessionController, :create
    delete "/logout", SessionController, :delete

    live_session :coach, on_mount: {HoopstackWeb.CoachAuth, :require_coach} do
      live "/", CoachLive, :index
      live "/players/:id", CoachLive, :show
    end

    # Public player workout demo (spec Plan 5). No auth — the share token is the credential.
    # Kept OUTSIDE live_session: this is a plain controller, not a LiveView.
    get "/w/:token", PlayerController, :show

    # Public "about the app" page (Polish). Linked from the coach rail.
    get "/about", AboutController, :show
    # The bonus deliverable: why the Live Cue Series is the right drill for this player.
    get "/about/adaptation", AboutController, :adaptation
  end

  scope "/", HoopstackWeb do
    pipe_through :api

    get "/health", HealthController, :show
  end

  scope "/api" do
    pipe_through :api

    get "/openapi.json", OpenApiSpex.Plug.RenderSpec, []
  end

  scope "/api", HoopstackWeb do
    pipe_through :api

    get "/workout/:share_token", WorkoutController, :show
  end
end
