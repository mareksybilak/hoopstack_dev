defmodule Hoopstack.Accounts do
  @moduledoc "The single coach account: seeded from env, authenticated in constant time."

  import Ecto.Query, only: [from: 2]

  alias Hoopstack.Accounts.Coach
  alias Hoopstack.Repo

  # A real bcrypt hash of a value nothing matches. Verified against when the username
  # is unknown, so response latency is not a username oracle.
  @dummy_hash Bcrypt.hash_pwd_salt("a-password-that-is-never-correct")

  @spec seed_coach!() :: :ok
  def seed_coach! do
    username = Application.fetch_env!(:hoopstack, :coach_username)
    password = Application.fetch_env!(:hoopstack, :coach_password)

    case Repo.one(from c in Coach, where: c.username == ^username) do
      nil ->
        %Coach{username: username, password_hash: Bcrypt.hash_pwd_salt(password)}
        |> Repo.insert!()

        :ok

      %Coach{} = coach ->
        # Env is the single source of truth for this account: when the password in env
        # changes (ops rotation), sync the stored hash on the next seed run.
        if Bcrypt.verify_pass(password, coach.password_hash) do
          :ok
        else
          coach
          |> Ecto.Changeset.change(password_hash: Bcrypt.hash_pwd_salt(password))
          |> Repo.update!()

          :ok
        end
    end
  end

  @spec authenticate(String.t(), String.t()) :: {:ok, Coach.t()} | :error
  def authenticate(username, password) when is_binary(username) and is_binary(password) do
    coach = Repo.one(from c in Coach, where: c.username == ^username)

    # bcrypt runs on both paths: a known user against its hash, an unknown user against
    # a dummy. Short-circuiting on `nil` would make an unknown user return ~100ms faster.
    if coach do
      if Bcrypt.verify_pass(password, coach.password_hash), do: {:ok, coach}, else: :error
    else
      Bcrypt.verify_pass(password, @dummy_hash)
      :error
    end
  end
end
