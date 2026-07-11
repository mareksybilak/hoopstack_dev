defmodule HoopstackWeb.HealthControllerTest do
  use HoopstackWeb.ConnCase, async: true

  alias Hoopstack.HealthCheck

  defmodule RaisingRepo do
    def query!(_sql, _params \\ []), do: raise("no route to host")
  end

  test "database_ok? is true against the real repo" do
    assert HealthCheck.database_ok?(Hoopstack.Repo) == true
  end

  test "database_ok? is false when the repo raises" do
    assert HealthCheck.database_ok?(RaisingRepo) == false
  end

  test "GET /health returns 200 with the version", %{conn: conn} do
    conn = get(conn, ~p"/health")
    body = json_response(conn, 200)
    assert body["status"] == "ok"
    assert is_binary(body["version"])
  end
end
