defmodule Hoopstack.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      HoopstackWeb.Telemetry,
      Hoopstack.Repo,
      {DNSCluster, query: Application.get_env(:hoopstack, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Hoopstack.PubSub},
      # Start a worker by calling: Hoopstack.Worker.start_link(arg)
      # {Hoopstack.Worker, arg},
      # Start to serve requests, typically the last entry
      HoopstackWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Hoopstack.Supervisor]

    with {:ok, pid} <- Supervisor.start_link(children, opts) do
      maybe_seed_coach()
      {:ok, pid}
    end
  end

  defp maybe_seed_coach do
    if Application.get_env(:hoopstack, :skip_seed, false) do
      :ok
    else
      # Best-effort: never crash boot. On a fresh DB the `coaches` table may not exist
      # yet (migrations are a separate deploy step, blue-green expand-then-switch). Log
      # and continue; the next boot after migration seeds. Crashing here would crash-loop.
      try do
        Hoopstack.Accounts.seed_coach!()
      rescue
        e ->
          require Logger

          Logger.warning(
            "coach seeding skipped: #{Exception.message(e)} (run migrations, then restart)"
          )

          :ok
      end
    end
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    HoopstackWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
