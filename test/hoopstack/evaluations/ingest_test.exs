defmodule Hoopstack.Evaluations.IngestTest do
  use Hoopstack.DataCase, async: true

  alias Hoopstack.Domain.RejectReason
  alias Hoopstack.Evaluations
  alias Hoopstack.Evaluations.Player

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()

  test "a valid upload is persisted byte-exact with a token and position" do
    raw = fixture("sample.json")
    assert {:ok, %Player{} = player} = Evaluations.ingest(raw)
    assert player.position == "PF"
    assert String.length(player.share_token) >= 16

    loaded = Repo.get!(Player, player.id)
    assert loaded.raw_text == raw
  end

  test "a valid upload records the one quality issue as a write-only audit" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    # The in-memory struct from Repo.insert! holds the changeset value: the outer key is
    # the string "issues", the inner map (from Map.from_struct) still has atom keys.
    assert %{"issues" => [issue]} = player.quality_json
    assert issue.field_path == "coach.evaluation.dm_recent_game_note"
  end

  test "a coach-only file is accepted and has no position" do
    {:ok, player} = Evaluations.ingest(fixture("coach_only.json"))
    assert player.position == nil
  end

  test "a malformed file is rejected and persists nothing" do
    assert {:reject, %RejectReason{code: :not_json}} = Evaluations.ingest(~s({"player":))
    assert Repo.all(Player) == []
  end

  test "a non-evaluation object is rejected" do
    assert {:reject, %RejectReason{code: :not_evaluation}} =
             Evaluations.ingest(~s({"team": {"name": "Lakers"}}))
  end

  test "an oversized upload is rejected without persisting" do
    huge =
      ~s({"player": {"evaluation": {}}, "pad": ") <> String.duplicate("x", 1_200_000) <> ~s("})

    assert {:error, :too_large} = Evaluations.ingest(huge)
    assert Repo.all(Player) == []
  end

  test "two uploads mint two distinct tokens" do
    {:ok, a} = Evaluations.ingest(fixture("sample.json"))
    {:ok, b} = Evaluations.ingest(fixture("guard.json"))
    assert a.share_token != b.share_token
    assert b.position == "PG"
  end
end
