defmodule Hoopstack.Release do
  @moduledoc """
  Release tasks run inside the production container, without Mix:

      bin/hoopstack eval "Hoopstack.Release.migrate()"
      bin/hoopstack eval "Hoopstack.Release.rollback(Hoopstack.Repo, 20260710233153)"

  `migrate/0` also seeds the coach account afterwards: the app boots before
  migrations exist (blue-green expand-then-switch), so boot-time seeding is
  best-effort and the deploy-time migrate is the reliable seeding point.
  """
  @app :hoopstack

  def migrate do
    load_app()

    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end

    seed()
  end

  def rollback(repo, version) do
    load_app()
    {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :down, to: version))
  end

  def seed do
    load_app()
    # seed_coach! hashes the password, so the bcrypt NIF must be up.
    {:ok, _} = Application.ensure_all_started(:bcrypt_elixir)

    for repo <- repos() do
      {:ok, _, _} =
        Ecto.Migrator.with_repo(repo, fn _repo -> Hoopstack.Accounts.seed_coach!() end)
    end

    :ok
  end

  defp repos, do: Application.fetch_env!(@app, :ecto_repos)
  defp load_app, do: Application.load(@app)
end
