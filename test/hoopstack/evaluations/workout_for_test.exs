defmodule Hoopstack.Evaluations.WorkoutForTest do
  use Hoopstack.DataCase, async: true

  alias Hoopstack.Evaluations

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()

  test "the sample token yields the exact adaptation-led workout" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    assert {:ok, workout} = Evaluations.workout_for(player.share_token)

    assert workout.focus == "He decides before he reads"
    assert workout.total_min == 55

    assert Enum.map(workout.drills, & &1.id) == [
             "warmup_dynamic",
             "live_cue_series",
             "late_clock_decisions",
             "finish_over_length",
             "pace_change_attack",
             "cooldown_mobility"
           ]

    cue = Enum.filter(workout.drills, & &1.is_cue_drill)
    assert Enum.map(cue, & &1.id) == ["live_cue_series"]
  end

  test "a different eval yields a different workout" do
    {:ok, sample} = Evaluations.ingest(fixture("sample.json"))
    {:ok, guard} = Evaluations.ingest(fixture("guard.json"))

    {:ok, sw} = Evaluations.workout_for(sample.share_token)
    {:ok, gw} = Evaluations.workout_for(guard.share_token)

    assert sw.focus != gw.focus
    assert sw.total_min == 55
    assert gw.total_min == 57
    refute "live_cue_series" in Enum.map(gw.drills, & &1.id)
  end

  test "every serialized drill carries the wire fields" do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    {:ok, workout} = Evaluations.workout_for(player.share_token)

    for drill <- workout.drills do
      assert is_binary(drill.id)
      assert is_binary(drill.name)
      assert is_binary(drill.description)
      assert is_binary(drill.kind)
      assert is_binary(drill.rationale)
      assert drill.duration_min > 0
      assert drill.players_needed == 1
      assert is_boolean(drill.is_cue_drill)
    end
  end

  test "an unknown token is :not_found" do
    assert Evaluations.workout_for("definitely-not-a-real-token") == :not_found
  end
end
