defmodule Hoopstack.Evaluations.ReadsTest do
  use Hoopstack.DataCase, async: true

  alias Hoopstack.Domain.Analyze
  alias Hoopstack.Evaluations
  alias Hoopstack.Evaluations.Player

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()

  setup do
    Application.put_env(:hoopstack, :public_base_url, "https://hoopstack.example.com")
    :ok
  end

  test "get_player fetches by id; unknown id is nil" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    assert %Player{} = Evaluations.get_player(player.id)
    assert Evaluations.get_player(Ecto.UUID.generate()) == nil
  end

  test "list_players is newest first" do
    {:ok, _} = Evaluations.ingest(fixture("sample.json"))
    {:ok, _} = Evaluations.ingest(fixture("guard.json"))
    assert [%Player{position: "PG"}, %Player{position: "PF"}] = Evaluations.list_players()
  end

  test "summary_for recomputes the analysis from raw_text" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    %{analysis: analysis} = Evaluations.summary_for(player)
    assert Analyze.start_here(analysis).detector == :prewiring
  end

  test "summary_for recomputes the quality report, never reads the stored audit" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))

    # Corrupt the write-only audit column. The read must not notice.
    from(p in Player, where: p.id == ^player.id)
    |> Repo.update_all(set: [quality_json: %{"issues" => [%{"field_path" => "a.lie"}]}])

    %{quality: report} = Evaluations.summary_for(Evaluations.get_player(player.id))
    assert [issue] = report.issues
    assert issue.field_path == "coach.evaluation.dm_recent_game_note"
  end

  test "share_url is built from public_base_url only" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))

    assert Evaluations.share_url(player) ==
             "https://hoopstack.example.com/w/#{player.share_token}"
  end
end
