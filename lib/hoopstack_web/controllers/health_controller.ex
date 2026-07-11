defmodule HoopstackWeb.HealthController do
  use HoopstackWeb, :controller

  def show(conn, _params) do
    if Hoopstack.HealthCheck.database_ok?() do
      json(conn, %{status: "ok", version: version()})
    else
      conn
      |> put_status(:service_unavailable)
      |> json(%{status: "unavailable", version: version()})
    end
  end

  defp version, do: to_string(Application.spec(:hoopstack, :vsn))
end
