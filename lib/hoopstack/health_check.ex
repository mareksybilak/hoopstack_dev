defmodule Hoopstack.HealthCheck do
  @moduledoc "A database round-trip for the health probe. `false` on any failure."

  @spec database_ok?(module) :: boolean
  def database_ok?(repo \\ Hoopstack.Repo) do
    repo.query!("SELECT 1", [])
    true
  rescue
    _ -> false
  end
end
