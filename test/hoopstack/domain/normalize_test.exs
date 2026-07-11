defmodule Hoopstack.Domain.NormalizeTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{CoachEvaluation, Normalize, PlayerEvaluation, Report, SkillArea}
  alias Hoopstack.Domain.Ordinals.{FatigueDrop, Frequency, MakeRange, Position, SeasonContext}

  @fixtures Path.expand("../../support/fixtures", __DIR__)

  defp sample, do: @fixtures |> Path.join("sample.json") |> File.read!() |> Jason.decode!()

  test "the provided sample normalizes cleanly except for NA" do
    {model, report} = Normalize.normalize(sample())
    assert %PlayerEvaluation{} = model.player_eval
    assert %CoachEvaluation{} = model.coach_eval
    assert Enum.map(report.issues, & &1.field_path) == ["coach.evaluation.dm_recent_game_note"]
    assert hd(report.issues).action == :unanswered
  end

  test "string scales become integers" do
    {model, _} = Normalize.normalize(sample())
    assert model.player_eval.role_clarity_score == 8
    assert model.coach_eval.skill_def_motor == 9
  end

  test "NA becomes :unanswered, not a coach observation" do
    {model, _} = Normalize.normalize(sample())
    assert model.coach_eval.dm_recent_game_note == :unanswered
  end

  test "verbose season labels resolve and disagree" do
    {model, _} = Normalize.normalize(sample())
    assert model.player_plan.plan_current_situation == %SeasonContext{name: :pre_season}
    assert model.coach_plan.plan_current_situation == %SeasonContext{name: :offseason}
  end

  test "ordinals and positions resolve" do
    {model, _} = Normalize.normalize(sample())
    assert model.player_eval.role_main_position == %Position{name: :pf}
    assert model.player_eval.dm_prewires_drive_move == %Frequency{name: :sometimes}
    assert model.player_eval.area_cs_make_range == %MakeRange{name: :r20_40}
    assert model.player_eval.area_read_fatigue_drop == %FatigueDrop{name: :moderate}
  end

  test "the ambiguous best-shot string is never parsed" do
    {model, _} = Normalize.normalize(sample())
    assert model.player_eval.shot_best_percentage_shot == "3/5 3pt"
  end

  test "skill taxonomy resolves on both sides" do
    {model, _} = Normalize.normalize(sample())

    assert model.player_plan.plan_selected_priorities ==
             [SkillArea.shooting(), SkillArea.ball_control()]

    assert model.coach_plan.plan_priority_1 == SkillArea.shooting()
    assert model.coach_plan.plan_priority_2 == SkillArea.defense_on_ball()
  end

  test "out of range scale is dropped, not clamped" do
    raw = %{"coach" => %{"evaluation" => %{"mind_compete_level" => "47"}}}
    {model, report} = Normalize.normalize(raw)
    assert model.coach_eval.mind_compete_level == :unanswered
    issue = Report.for_path(report, "coach.evaluation.mind_compete_level")
    assert issue.action == :dropped
    assert issue.raw_value == "47"
  end

  test "non-numeric scale message names the value" do
    raw = %{"coach" => %{"evaluation" => %{"mind_compete_level" => "very high"}}}
    {_, report} = Normalize.normalize(raw)
    issue = Report.for_path(report, "coach.evaluation.mind_compete_level")

    assert issue.message ==
             ~s(Coach evaluation · mindset compete level: "very high" isn't a 1-10 rating, so it was ignored.)
  end

  test "unknown option label is dropped, never defaulted" do
    raw = %{"player" => %{"evaluation" => %{"dm_pauses_on_open_looks" => "occasionally-ish"}}}
    {model, report} = Normalize.normalize(raw)
    assert model.player_eval.dm_pauses_on_open_looks == :unanswered
    assert Report.for_path(report, "player.evaluation.dm_pauses_on_open_looks").action == :dropped
  end

  test "percent with a sign is coerced" do
    raw = %{"player" => %{"evaluation" => %{"growth_live_read_pct" => "15%"}}}
    {model, report} = Normalize.normalize(raw)
    assert model.player_eval.growth_live_read_pct == 15.0
    assert Report.for_path(report, "player.evaluation.growth_live_read_pct").action == :coerced
  end

  test "missing keys produce no issues" do
    {model, report} = Normalize.normalize(%{"player" => %{"evaluation" => %{}}})
    assert Report.empty?(report)
    assert model.coach_eval == :unanswered
  end

  test "a missing section leaves that submodel :unanswered" do
    {model, _} = Normalize.normalize(%{"coach" => %{"evaluation" => %{"skill_def_motor" => "9"}}})
    assert model.player_eval == :unanswered
    assert model.coach_plan == :unanswered
    assert %CoachEvaluation{} = model.coach_eval
  end

  test "semantic nulls all collapse" do
    for null <- ["", "   ", "NA", "N/A", "-"] do
      raw = %{"coach" => %{"evaluation" => %{"dm_recent_game_note" => null}}}
      {model, _} = Normalize.normalize(raw)
      assert model.coach_eval.dm_recent_game_note == :unanswered, "for #{inspect(null)}"
    end
  end
end
