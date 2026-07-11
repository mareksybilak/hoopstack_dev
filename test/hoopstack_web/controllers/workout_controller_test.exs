defmodule HoopstackWeb.WorkoutControllerTest do
  use HoopstackWeb.ConnCase, async: true

  import OpenApiSpex.TestAssertions

  alias Hoopstack.Evaluations

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()

  test "the sample token returns valid workout json", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    conn = get(conn, ~p"/api/workout/#{player.share_token}")
    body = json_response(conn, 200)

    assert body["focus"] == "He decides before he reads"
    assert body["total_min"] == 55
    assert_schema(body, "WorkoutResponse", HoopstackWeb.ApiSpec.spec())
  end

  test "the workout endpoint needs no authentication", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    # No auth header set by ConnCase; a 200 proves the route is public.
    assert conn |> get(~p"/api/workout/#{player.share_token}") |> json_response(200)
  end

  test "an unknown token is a generic 404", %{conn: conn} do
    conn = get(conn, ~p"/api/workout/definitely-not-real")
    assert json_response(conn, 404) == %{"error" => "Not found."}
  end

  test "the openapi document is served and describes the workout path", %{conn: conn} do
    conn = get(conn, ~p"/api/openapi.json")
    assert %{"openapi" => _, "paths" => paths} = json_response(conn, 200)
    assert Map.has_key?(paths, "/api/workout/{share_token}")
  end
end
