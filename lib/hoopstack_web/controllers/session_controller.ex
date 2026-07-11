defmodule HoopstackWeb.SessionController do
  use HoopstackWeb, :controller

  alias Hoopstack.Accounts
  alias HoopstackWeb.CoachAuth

  def new(conn, _params) do
    render(conn, :new,
      error: nil,
      show_demo: Application.get_env(:hoopstack, :show_demo_credentials, false)
    )
  end

  def create(conn, %{"username" => username, "password" => password}) do
    case Accounts.authenticate(username, password) do
      {:ok, coach} ->
        conn
        |> CoachAuth.put_coach_session(coach)
        |> redirect(to: ~p"/")

      :error ->
        conn
        |> put_status(:ok)
        |> render(:new,
          error: "Wrong username or password.",
          show_demo: Application.get_env(:hoopstack, :show_demo_credentials, false)
        )
    end
  end

  def delete(conn, _params) do
    conn
    |> CoachAuth.clear_coach_session()
    |> redirect(to: ~p"/login")
  end
end
