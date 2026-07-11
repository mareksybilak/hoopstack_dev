defmodule HoopstackWeb.PlayerController do
  @moduledoc """
  Serves the player workout demo shell at `/w/:token`.

  This is a demo of the future Flutter app (spec D15): the controller renders only
  the phone-frame shell and embeds the share token. It performs no auth and no token
  validation — the client-side `player.js` fetches `GET /api/workout/:token`, which is
  where an unknown token turns into a 404. Rendered as a standalone document (root
  layout disabled) so it loads `player.js`, not the coach app's LiveView client.
  """
  use HoopstackWeb, :controller

  def show(conn, %{"token" => token}) do
    conn
    |> put_root_layout(false)
    |> put_layout(false)
    |> render(:show, token: token)
  end
end
