defmodule Hoopstack.Accounts.Coach do
  use Ecto.Schema

  @type t :: %__MODULE__{}

  schema "coaches" do
    field :username, :string
    field :password_hash, :string
    timestamps()
  end
end
