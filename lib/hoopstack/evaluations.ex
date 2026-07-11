defmodule Hoopstack.Evaluations do
  @moduledoc """
  Persist evaluations and serve everything derived by recomputing from the stored
  bytes. Nothing derived is read back from a column — the analysis, quality report,
  and workout are always re-run from `raw_text`, so the coach summary and the player
  workout cannot drift from each other or from the engine.
  """

  import Ecto.Query, only: [from: 2]

  alias Hoopstack.Domain.Analysis
  alias Hoopstack.Domain.Analyze
  alias Hoopstack.Domain.Drills.Select
  alias Hoopstack.Domain.Eval
  alias Hoopstack.Domain.Normalize
  alias Hoopstack.Domain.Ordinals.Position
  alias Hoopstack.Domain.Parse
  alias Hoopstack.Domain.PlayerEvaluation
  alias Hoopstack.Domain.Report
  alias Hoopstack.Evaluations.Player
  alias Hoopstack.Evaluations.WorkoutJson
  alias Hoopstack.Repo

  @max_upload_bytes 1_000_000

  @spec ingest(binary) ::
          {:ok, Player.t()} | {:reject, Hoopstack.Domain.RejectReason.t()} | {:error, :too_large}
  def ingest(raw) when is_binary(raw) do
    if byte_size(raw) > @max_upload_bytes do
      {:error, :too_large}
    else
      case Parse.parse(raw) do
        {:reject, reason} ->
          {:reject, reason}

        {:ok, map} ->
          {model, report} = Normalize.normalize(map)

          %Player{}
          |> Player.changeset(%{
            position: position_of(model),
            share_token: new_share_token(),
            uploaded_at: DateTime.utc_now(),
            raw_text: raw,
            quality_json: %{"issues" => Enum.map(report.issues, &Map.from_struct/1)}
          })
          |> Repo.insert!()
          |> then(&{:ok, &1})
      end
    end
  end

  defp position_of(%Eval{
         player_eval: %PlayerEvaluation{role_main_position: %Position{name: name}}
       }),
       do: String.upcase(Atom.to_string(name))

  defp position_of(_model), do: nil

  @spec get_player(Ecto.UUID.t()) :: Player.t() | nil
  def get_player(id), do: Repo.get(Player, id)

  @spec list_players() :: [Player.t()]
  def list_players do
    Repo.all(from p in Player, order_by: [desc: p.uploaded_at, desc: p.id])
  end

  @spec summary_for(Player.t()) :: %{analysis: Analysis.t(), quality: Report.t()}
  def summary_for(%Player{raw_text: raw}) do
    {:ok, map} = Parse.parse(raw)
    {model, report} = Normalize.normalize(map)
    %{analysis: Analyze.analyze(model), quality: report}
  end

  @spec workout_for(binary) :: {:ok, map} | :not_found
  def workout_for(token) when is_binary(token) do
    case Repo.one(from p in Player, where: p.share_token == ^token) do
      nil ->
        :not_found

      %Player{} = player ->
        %{analysis: analysis} = summary_for(player)
        {:ok, WorkoutJson.to_map(Select.select(analysis))}
    end
  end

  @spec share_url(Player.t()) :: binary
  def share_url(%Player{share_token: token}) do
    Application.fetch_env!(:hoopstack, :public_base_url) <> "/w/" <> token
  end

  defp new_share_token do
    :crypto.strong_rand_bytes(12) |> Base.url_encode64(padding: false)
  end
end
