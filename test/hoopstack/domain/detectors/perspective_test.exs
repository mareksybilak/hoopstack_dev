defmodule Hoopstack.Domain.Detectors.PerspectiveTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.Detectors.{CrossPerspective, PriorityAlignment, SeasonContext}

  alias Hoopstack.Domain.{
    CoachEvaluation,
    CoachPlan,
    Eval,
    Normalize,
    PlayerEvaluation,
    PlayerPlan,
    SkillArea
  }

  alias Hoopstack.Domain.Ordinals.SeasonContext, as: Season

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

  test "cross_perspective abstains without a coach block" do
    model = %Eval{player_eval: %PlayerEvaluation{role_clarity_score: 8}}
    assert CrossPerspective.run(model) == []
  end

  test "cross_perspective reports agreement when deltas are small" do
    kinds = sample_model() |> CrossPerspective.run() |> Enum.map(& &1.kind) |> MapSet.new()
    assert MapSet.member?(kinds, :agreement)
    refute MapSet.member?(kinds, :conflict)
  end

  test "cross_perspective flags a conflict at delta three" do
    model = %Eval{
      player_eval: %PlayerEvaluation{role_clarity_score: 9},
      coach_eval: %CoachEvaluation{role_grasp_score: 5}
    }

    [finding] = CrossPerspective.run(model)
    assert finding.kind == :conflict
    assert finding.severity == 60
    assert length(finding.evidence) == 2
  end

  test "season_context fires on the sample because the forms disagree" do
    [finding] = SeasonContext.run(sample_model())
    assert finding.kind == :context
    assert finding.severity == 70
    assert finding.skill_tags == []
  end

  test "season_context is silent when the forms agree" do
    model = %Eval{
      player_plan: %PlayerPlan{plan_current_situation: %Season{name: :offseason}},
      coach_plan: %CoachPlan{plan_current_situation: %Season{name: :offseason}}
    }

    assert SeasonContext.run(model) == []
  end

  test "priority_alignment finds the anchor and the blind spots" do
    by_kind = sample_model() |> PriorityAlignment.run() |> Map.new(&{&1.kind, &1})
    assert SkillArea.shooting() in by_kind[:agreement].skill_tags
    blind = by_kind[:gap]
    assert blind.severity == 60
    assert SkillArea.defense_on_ball() in blind.skill_tags
    assert SkillArea.finishing() in blind.skill_tags
    refute SkillArea.shooting() in blind.skill_tags
  end

  test "priority_alignment flags the over-weighted choice" do
    conflicts = sample_model() |> PriorityAlignment.run() |> Enum.filter(&(&1.kind == :conflict))
    assert length(conflicts) == 1
    assert SkillArea.ball_control() in hd(conflicts).skill_tags
  end

  test "priority_alignment abstains without both plans" do
    model = %Eval{player_plan: %PlayerPlan{plan_selected_priorities: [SkillArea.shooting()]}}
    assert PriorityAlignment.run(model) == []
  end

  test "priority_alignment does not abstain when player picks are unknown-only but non-empty" do
    model = %Eval{
      player_plan: %PlayerPlan{plan_selected_priorities: [SkillArea.from_label("juggling")]},
      coach_plan: %CoachPlan{plan_priority_1: SkillArea.shooting()}
    }

    assert [finding] = PriorityAlignment.run(model)
    assert finding.kind == :gap
    assert finding.severity == 60
  end

  test "priority_alignment abstains (no crash) when plan_selected_priorities is :unanswered" do
    # Normalize coerces a blank/"NA" multi-select to :unanswered, not []. The detector must
    # abstain like the oracle (whose UNANSWERED was falsy), not crash on Enum.filter.
    model = %Eval{
      player_plan: %PlayerPlan{plan_selected_priorities: :unanswered},
      coach_plan: %CoachPlan{plan_priority_1: SkillArea.shooting()}
    }

    assert PriorityAlignment.run(model) == []
  end
end
