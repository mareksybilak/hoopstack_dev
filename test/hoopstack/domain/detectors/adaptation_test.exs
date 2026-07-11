defmodule Hoopstack.Domain.Detectors.AdaptationTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Normalize, PlayerEvaluation, SkillArea}
  alias Hoopstack.Domain.Detectors.{Adaptation, Prewiring}
  alias Hoopstack.Domain.Ordinals.Frequency

  @fixtures Path.expand("../../../support/fixtures", __DIR__)
  defp sample_model do
    {model, _} =
      @fixtures
      |> Path.join("sample.json")
      |> File.read!()
      |> Jason.decode!()
      |> Normalize.normalize()

    model
  end

  test "adaptation detectors are named for the selector" do
    assert Enum.sort(Adaptation.detectors()) == [:practice_structure, :prewiring]
  end

  test "prewiring is the highest-severity gap in the sample" do
    [f] = Prewiring.run(sample_model())
    assert f.kind == :gap
    assert f.severity == 90
    assert SkillArea.awareness_dm() in f.skill_tags
  end

  test "prewiring requires both perspectives to agree" do
    model = %Eval{
      player_eval: %PlayerEvaluation{dm_prewires_drive_move: %Frequency{name: :sometimes}},
      coach_eval: %CoachEvaluation{dm_prewired_choices: %Frequency{name: :never}}
    }

    assert Prewiring.run(model) == []
  end

  test "prewiring corroborating fields appear as evidence" do
    [f] = Prewiring.run(sample_model())
    paths = Enum.map(f.evidence, & &1.field_path)
    assert "player.evaluation.dm_prewires_drive_move" in paths
    assert "coach.evaluation.dm_prewired_choices" in paths
    assert "player.evaluation.area_read_fatigue_drop" in paths
    assert "player.evaluation.area_cs_drop_conditions" in paths
  end
end
