defmodule Hoopstack.Domain.PipelineTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Analyze, Normalize, Parse}
  alias Hoopstack.Domain.Drills.Select

  @fixtures Path.expand("../../support/fixtures", __DIR__)

  defp run(name) do
    {:ok, raw} = @fixtures |> Path.join(name) |> File.read!() |> Parse.parse()
    {model, report} = Normalize.normalize(raw)
    analysis = Analyze.analyze(model)
    {analysis, Select.select(analysis), report}
  end

  test "sample.json — the exact adaptation-led workout" do
    {analysis, workout, _} = run("sample.json")
    assert Analyze.start_here(analysis).detector == :prewiring
    assert workout.focus == "He decides before he reads"
    assert workout.total_min == 55

    assert Enum.map(workout.drills, & &1.drill.id) == [
             :warmup_dynamic,
             :live_cue_series,
             :late_clock_decisions,
             :finish_over_length,
             :pace_change_attack,
             :cooldown_mobility
           ]
  end

  test "guard.json — a genuinely different player and session" do
    {analysis, workout, _} = run("guard.json")
    assert Analyze.start_here(analysis).detector == :priority_alignment
    assert workout.focus == "The player is not asking to work on what the coach ranks highest"
    assert workout.total_min == 57

    assert Enum.map(workout.drills, & &1.drill.id) == [
             :warmup_dynamic,
             :pace_change_attack,
             :weak_hand_pullup_ladder,
             :catch_shoot_volume,
             :closeout_footwork,
             :cooldown_mobility
           ]

    refute :live_cue_series in Enum.map(workout.drills, & &1.drill.id)
  end

  test "a coach-only file degrades instead of failing" do
    {analysis, workout, _} = run("coach_only.json")
    refute MapSet.member?(analysis.fired, :cross_perspective)
    refute MapSet.member?(analysis.fired, :prewiring)
    assert workout.total_min in 55..65
  end

  test "broken files are rejected before anything is derived" do
    for {name, code} <- [
          {"not_json", :not_json},
          {"array", :not_object},
          {"no_sections", :not_evaluation}
        ] do
      body =
        case name do
          "not_json" -> ~s({"player": {"evaluation": )
          "array" -> "[1, 2, 3]"
          "no_sections" -> ~s({"team": {"name": "Lakers"}})
        end

      assert {:reject, %{code: ^code}} = Parse.parse(body)
    end
  end

  test "every evidence field path points at a real key in the raw JSON" do
    raw = @fixtures |> Path.join("sample.json") |> File.read!() |> Jason.decode!()
    {analysis, _, _} = run("sample.json")

    for finding <- analysis.findings, e <- finding.evidence do
      [actor, section, field] = String.split(e.field_path, ".")
      section_key = if section == "evaluation", do: "evaluation", else: "development_plan"
      assert Map.has_key?(raw[actor][section_key], field), e.field_path
    end
  end
end
