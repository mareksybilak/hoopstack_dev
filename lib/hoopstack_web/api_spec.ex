defmodule HoopstackWeb.ApiSpec do
  @moduledoc "The OpenAPI document for the public JSON API, built from the router."

  @behaviour OpenApiSpex.OpenApi

  alias OpenApiSpex.{Info, OpenApi, Paths, Server}

  @impl OpenApiSpex.OpenApi
  def spec do
    %OpenApi{
      servers: [%Server{url: "/"}],
      info: %Info{title: "hoopstack", version: to_string(Application.spec(:hoopstack, :vsn))},
      paths: Paths.from_router(HoopstackWeb.Router)
    }
    |> OpenApiSpex.resolve_schema_modules()
  end
end
