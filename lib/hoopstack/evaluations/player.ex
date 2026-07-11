defmodule Hoopstack.Evaluations.Player do
  use Ecto.Schema

  import Ecto.Changeset

  @type t :: %__MODULE__{}

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "players" do
    field :position, :string
    field :share_token, :string
    field :uploaded_at, :utc_datetime_usec
    field :schema_version, :integer, default: 1
    field :raw_text, :string
    field :quality_json, :map, default: %{}
    timestamps()
  end

  @doc false
  def changeset(player, attrs) do
    player
    |> cast(attrs, [
      :position,
      :share_token,
      :uploaded_at,
      :schema_version,
      :raw_text,
      :quality_json
    ])
    |> validate_required([:share_token, :uploaded_at, :raw_text])
    |> unique_constraint(:share_token)
  end
end
