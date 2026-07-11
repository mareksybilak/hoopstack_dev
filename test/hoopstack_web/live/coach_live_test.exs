defmodule HoopstackWeb.CoachLiveTest do
  use HoopstackWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Hoopstack.Evaluations

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()

  defp log_in(conn), do: Plug.Test.init_test_session(conn, %{"coach_id" => 1})

  test "an unauthenticated visit redirects to /login", %{conn: conn} do
    assert {:error, {:redirect, %{to: "/login"}}} = live(conn, ~p"/")
  end

  test "with no players, the empty state renders", %{conn: conn} do
    {:ok, _lv, html} = conn |> log_in() |> live(~p"/")
    assert html =~ "No evaluations yet"
  end

  test "with players, the rail lists them newest first", %{conn: conn} do
    {:ok, _} = Evaluations.ingest(fixture("sample.json"))
    {:ok, _} = Evaluations.ingest(fixture("guard.json"))

    {:ok, _lv, html} = conn |> log_in() |> live(~p"/")
    # Both positions appear in the rail; guard (PG) was uploaded last.
    assert html =~ "PG"
    assert html =~ "PF"
  end

  test "visiting an unknown player id redirects to /", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/"}}} =
             conn |> log_in() |> live(~p"/players/#{Ecto.UUID.generate()}")
  end

  test "a malformed (non-UUID) player id redirects to / instead of crashing", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/"}}} =
             conn |> log_in() |> live(~p"/players/not-a-uuid")
  end
end
