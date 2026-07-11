defmodule HoopstackWeb.SessionControllerTest do
  use HoopstackWeb.ConnCase, async: true

  setup do
    Application.put_env(:hoopstack, :coach_username, "coach")
    Application.put_env(:hoopstack, :coach_password, "hoopstack")
    Hoopstack.Accounts.seed_coach!()
    :ok
  end

  test "GET /login renders the form with username and password fields", %{conn: conn} do
    html = conn |> get(~p"/login") |> html_response(200)
    assert html =~ ~s(name="username")
    assert html =~ ~s(name="password")
  end

  test "GET /login shows the demo credential hint in test config", %{conn: conn} do
    html = conn |> get(~p"/login") |> html_response(200)
    assert html =~ "coach" and html =~ "hoopstack"
  end

  test "POST /login with valid credentials sets the session and redirects", %{conn: conn} do
    conn = post(conn, ~p"/login", %{"username" => "coach", "password" => "hoopstack"})
    assert redirected_to(conn) == ~p"/"
    assert get_session(conn, :coach_id)
  end

  test "POST /login with a wrong password re-renders with the error message", %{conn: conn} do
    conn = post(conn, ~p"/login", %{"username" => "coach", "password" => "nope"})
    assert html_response(conn, 200) =~ "Wrong username or password"
    refute get_session(conn, :coach_id)
  end

  test "DELETE /logout clears the session", %{conn: conn} do
    conn =
      conn
      |> post(~p"/login", %{"username" => "coach", "password" => "hoopstack"})
      |> delete(~p"/logout")

    assert redirected_to(conn) == ~p"/login"
    assert get_session(conn, :coach_id) == nil
  end
end
