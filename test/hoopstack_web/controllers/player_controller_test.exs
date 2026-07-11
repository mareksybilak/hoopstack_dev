defmodule HoopstackWeb.PlayerControllerTest do
  use HoopstackWeb.ConnCase, async: true

  test "GET /w/:token serves the player shell (200, no auth redirect)", %{conn: conn} do
    conn = get(conn, ~p"/w/abc123")
    html = html_response(conn, 200)
    assert html =~ ~s(data-share-token="abc123")
    assert html =~ "/assets/js/player.js"
  end

  test "the shell embeds whatever token is in the path (no server-side validation)", %{conn: conn} do
    html = conn |> get(~p"/w/does-not-exist") |> html_response(200)
    assert html =~ ~s(data-share-token="does-not-exist")
  end

  test "the shell is a standalone document, not the coach root layout", %{conn: conn} do
    html = conn |> get(~p"/w/abc123") |> html_response(200)
    # The coach root layout loads app.js (the LiveView client); the player shell must not.
    refute html =~ "/assets/js/app.js"
  end
end
