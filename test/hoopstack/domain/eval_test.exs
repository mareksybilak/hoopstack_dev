defmodule Hoopstack.Domain.EvalTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{
    CoachEvaluation,
    CoachPlan,
    Eval,
    PlayerEvaluation,
    PlayerPlan,
    SkillArea
  }

  alias Hoopstack.Domain.Ordinals.{Frequency, Position}

  test "every eval field defaults to :unanswered" do
    p = %PlayerEvaluation{}
    assert p.role_clarity_score == :unanswered
    assert p.dm_recent_decision_example == :unanswered
    assert p.shot_self_belief == :unanswered
  end

  test "plan_selected_priorities defaults to an empty list, not :unanswered" do
    assert %PlayerPlan{}.plan_selected_priorities == []
  end

  test "fields hold typed values" do
    p = %PlayerEvaluation{
      role_main_position: %Position{name: :pf},
      role_clarity_score: 8,
      dm_pauses_on_open_looks: %Frequency{name: :sometimes}
    }

    assert p.role_clarity_score == 8
    assert p.dm_pauses_on_open_looks == %Frequency{name: :sometimes}
  end

  test "an Eval tolerates a missing coach block" do
    e = %Eval{player_eval: %PlayerEvaluation{}, player_plan: %PlayerPlan{}}
    assert e.coach_eval == :unanswered
    assert e.coach_plan == :unanswered
    assert e.schema_version == 1
  end

  test "ranked_priorities pairs SkillAreas with their 1-based rank, skipping gaps" do
    plan = %CoachPlan{
      plan_priority_1: SkillArea.shooting(),
      plan_priority_2: :unanswered,
      plan_priority_3: SkillArea.finishing()
    }

    assert CoachPlan.ranked_priorities(plan) ==
             [{1, SkillArea.shooting()}, {3, SkillArea.finishing()}]
  end

  test "coach-only construction leaves player blocks unanswered" do
    e = %Eval{coach_eval: %CoachEvaluation{}, coach_plan: %CoachPlan{}}
    assert e.player_eval == :unanswered
  end
end
