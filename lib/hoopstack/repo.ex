defmodule Hoopstack.Repo do
  use Ecto.Repo,
    otp_app: :hoopstack,
    adapter: Ecto.Adapters.Postgres
end
