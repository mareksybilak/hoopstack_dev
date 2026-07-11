defmodule Hoopstack.Domain.Detectors.MindsetTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Normalize, PlayerEvaluation}
  alias Hoopstack.Domain.Detectors.{CoachIdentity, ConfirmedStrength, EmotionalRegulation}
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

  test "emotional_regulation fires when the coach rates control lower" do
    [f] = EmotionalRegulation.run(sample_model())
    assert f.kind == :gap
    assert f.severity == 45
  end

  test "emotional_regulation is silent when emotion never affects shots" do
    model = %Eval{
      player_eval: %PlayerEvaluation{
        mind_affects_shot_choice: %Frequency{name: :never},
        mind_self_belief: 7
      },
      coach_eval: %CoachEvaluation{mind_emotion_control: 6}
    }

    assert EmotionalRegulation.run(model) == []
  end

  test "confirmed_strength requires both parties at eight or above" do
    findings = ConfirmedStrength.run(sample_model())
    assert Enum.all?(findings, &(&1.kind == :strength))
    assert Enum.all?(findings, &(&1.severity == 15))
    assert Enum.any?(findings, &(&1.headline =~ "motor" or &1.headline =~ "Compete"))
  end

  test "coach_identity quotes verbatim and carries no weight" do
    [f] = CoachIdentity.run(sample_model())
    assert f.kind == :context
    assert f.severity == 0
    assert f.skill_tags == []
    assert f.detail =~ "3&D"
  end

  test "coach_identity is silent without notes" do
    assert CoachIdentity.run(%Eval{coach_eval: %CoachEvaluation{}}) == []
  end
end
