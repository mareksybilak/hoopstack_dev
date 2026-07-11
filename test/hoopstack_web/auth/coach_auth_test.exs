defmodule HoopstackWeb.CoachAuthTest do
  use HoopstackWeb.ConnCase, async: true

  alias HoopstackWeb.CoachAuth

  setup %{conn: conn} do
    conn = conn |> Plug.Test.init_test_session(%{}) |> fetch_flash()
    %{conn: conn}
  end

  test "require_coach redirects to /login when there is no session coach", %{conn: conn} do
    conn = CoachAuth.require_coach(conn, [])
    assert conn.halted
    assert redirected_to(conn) == ~p"/login"
  end

  test "require_coach passes through when a coach is in the session", %{conn: conn} do
    conn =
      conn |> CoachAuth.put_coach_session(%Hoopstack.Accounts.Coach{id: 1, username: "coach"})

    conn = CoachAuth.require_coach(conn, [])
    refute conn.halted
  end

  test "clear_coach_session removes the coach", %{conn: conn} do
    conn =
      conn
      |> CoachAuth.put_coach_session(%Hoopstack.Accounts.Coach{id: 1, username: "coach"})
      |> CoachAuth.clear_coach_session()

    assert get_session(conn, :coach_id) == nil
  end

  test "on_mount :require_coach halts with a redirect when unauthenticated" do
    socket = %Phoenix.LiveView.Socket{}
    assert {:halt, _socket} = CoachAuth.on_mount(:require_coach, %{}, %{}, socket)
  end

  test "on_mount :require_coach continues when the session has a coach" do
    socket = %Phoenix.LiveView.Socket{}
    assert {:cont, _socket} = CoachAuth.on_mount(:require_coach, %{}, %{"coach_id" => 1}, socket)
  end
end
