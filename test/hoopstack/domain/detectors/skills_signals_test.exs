defmodule Hoopstack.Domain.Detectors.SkillsSignalsTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Normalize, PlayerEvaluation, SkillArea}
  alias Hoopstack.Domain.Detectors.{Asymmetry, PracticeStructure, TrustedUntakenShot}
  alias Hoopstack.Domain.Ordinals.{Frequency, MakeRange}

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

  test "asymmetry catches the pull-up hand gap" do
    pullup = sample_model() |> Asymmetry.run() |> Enum.find(&(&1.headline =~ "Pull-up"))
    assert pullup.kind == :asymmetry
    assert pullup.severity == 65
    assert SkillArea.shooting() in pullup.skill_tags
  end

  test "asymmetry catches contact versus length (per-pair threshold of 2)" do
    finishing = sample_model() |> Asymmetry.run() |> Enum.find(&(&1.headline =~ "Finishing"))
    assert SkillArea.finishing() in finishing.skill_tags
  end

  test "asymmetry is silent below the threshold" do
    model = %Eval{
      player_eval: %PlayerEvaluation{area_otd_pullup_right: 6, area_otd_pullup_left: 7}
    }

    assert Asymmetry.run(model) == []
  end

  test "practice_structure fires on high volume, low live reads" do
    [f] = PracticeStructure.run(sample_model())
    assert f.kind == :gap
    assert f.severity == 65
  end

  test "practice_structure is silent when the live-read share is healthy" do
    model = %Eval{
      player_eval: %PlayerEvaluation{growth_weekly_intent_hours: 16.0, growth_live_read_pct: 45.0}
    }

    assert PracticeStructure.run(model) == []
  end

  test "trusted_untaken_shot fires on the sample and attaches the free text as evidence" do
    [f] = TrustedUntakenShot.run(sample_model())
    assert f.kind == :gap
    assert f.severity == 78
    assert SkillArea.shooting() in f.skill_tags
    paths = Enum.map(f.evidence, & &1.field_path)
    assert "player.evaluation.shot_best_percentage_shot" in paths
    assert "3/5 3pt" in Enum.map(f.evidence, & &1.value)
  end

  test "trusted_untaken_shot never fires on free text alone" do
    model = %Eval{
      player_eval: %PlayerEvaluation{shot_best_percentage_shot: "3/5 3pt"},
      coach_eval: %CoachEvaluation{skill_top_reliable_action: "Catch n shoot"}
    }

    assert TrustedUntakenShot.run(model) == []
  end

  test "trusted_untaken_shot is silent when the player takes the shot" do
    model = %Eval{
      player_eval: %PlayerEvaluation{
        shot_skips_open_catch_shoot: %Frequency{name: :never},
        area_cs_make_range: %MakeRange{name: :r60_80}
      },
      coach_eval: %CoachEvaluation{skill_cs_dependability: 8}
    }

    assert TrustedUntakenShot.run(model) == []
  end

  test "trusted_untaken_shot reports the actual make-range band, not a hardcoded one" do
    model = %Eval{
      player_eval: %PlayerEvaluation{
        shot_skips_open_catch_shoot: %Frequency{name: :sometimes},
        area_cs_make_range: %MakeRange{name: :r0_20}
      },
      coach_eval: %CoachEvaluation{skill_cs_dependability: 6}
    }

    [finding] = TrustedUntakenShot.run(model)

    make_ev =
      Enum.find(finding.evidence, &(&1.field_path == "player.evaluation.area_cs_make_range"))

    assert make_ev.value == "0-20%"
  end
end
