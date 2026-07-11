defmodule HoopstackWeb.CoachAuth do
  @moduledoc "Session-based auth for the single coach account."

  use HoopstackWeb, :verified_routes

  import Plug.Conn
  import Phoenix.Controller, only: [redirect: 2]

  alias Hoopstack.Accounts.Coach

  @spec put_coach_session(Plug.Conn.t(), Coach.t()) :: Plug.Conn.t()
  def put_coach_session(conn, %Coach{id: id}) do
    conn
    |> renew_session()
    |> put_session(:coach_id, id)
  end

  @spec clear_coach_session(Plug.Conn.t()) :: Plug.Conn.t()
  def clear_coach_session(conn), do: renew_session(conn)

  @spec require_coach(Plug.Conn.t(), keyword) :: Plug.Conn.t()
  def require_coach(conn, _opts) do
    if get_session(conn, :coach_id) do
      conn
    else
      conn
      |> redirect(to: ~p"/login")
      |> halt()
    end
  end

  def on_mount(:require_coach, _params, session, socket) do
    if session["coach_id"] do
      {:cont, socket}
    else
      {:halt, Phoenix.LiveView.redirect(socket, to: ~p"/login")}
    end
  end

  defp renew_session(conn) do
    conn
    |> configure_session(renew: true)
    |> clear_session()
  end
end
