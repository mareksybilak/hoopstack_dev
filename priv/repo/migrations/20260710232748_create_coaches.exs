defmodule Hoopstack.Repo.Migrations.CreateCoaches do
  use Ecto.Migration

  def change do
    create table(:coaches) do
      add :username, :string, null: false
      add :password_hash, :string, null: false
      timestamps()
    end

    create unique_index(:coaches, [:username])
  end
end
