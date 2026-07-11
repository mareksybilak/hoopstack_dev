defmodule Hoopstack.Evaluations.PlayerTest do
  use Hoopstack.DataCase, async: true

  alias Hoopstack.Evaluations.Player

  test "a player round-trips its byte-exact raw_text and jsonb quality" do
    raw = ~s({"player": {"evaluation": {"role_clarity_score": "8"}}})

    player =
      %Player{}
      |> Player.changeset(%{
        position: "PF",
        share_token: "tok-abc",
        uploaded_at: DateTime.utc_now(),
        raw_text: raw,
        quality_json: %{"issues" => [%{"field_path" => "coach.evaluation.dm_recent_game_note"}]}
      })
      |> Repo.insert!()

    loaded = Repo.get!(Player, player.id)
    assert loaded.raw_text == raw
    assert loaded.schema_version == 1

    assert hd(loaded.quality_json["issues"])["field_path"] ==
             "coach.evaluation.dm_recent_game_note"

    assert is_binary(loaded.id)
  end

  test "position is optional (no player-name field exists in the schema)" do
    player =
      %Player{}
      |> Player.changeset(%{
        share_token: "tok-2",
        uploaded_at: DateTime.utc_now(),
        raw_text: "{}"
      })
      |> Repo.insert!()

    assert player.position == nil
  end

  test "share_token is required and unique" do
    attrs = %{share_token: "dup", uploaded_at: DateTime.utc_now(), raw_text: "{}"}
    %Player{} |> Player.changeset(attrs) |> Repo.insert!()

    assert {:error, changeset} = %Player{} |> Player.changeset(attrs) |> Repo.insert()
    assert %{share_token: _} = errors_on(changeset)
  end
end
