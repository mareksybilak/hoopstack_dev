defmodule Hoopstack.Repo.Migrations.CreatePlayers do
  use Ecto.Migration

  def change do
    create table(:players, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :position, :string
      add :share_token, :string, null: false
      add :uploaded_at, :utc_datetime_usec, null: false
      add :schema_version, :integer, null: false, default: 1
      add :raw_text, :text, null: false
      # A single jsonb OBJECT, wrapping the audit as %{"issues" => [...]}. Not jsonb[]:
      # Ecto's `{:array, :map}` targets a native jsonb[] column, which this is not — the
      # `:map` type over a jsonb object is the well-trodden pairing.
      add :quality_json, :jsonb, null: false, default: "{}"
      timestamps()
    end

    create unique_index(:players, [:share_token])
    create index(:players, [:uploaded_at])
  end
end
