defmodule Hoopstack.Domain.AnalyzeTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Analyze, Eval, Finding, Normalize, SkillArea}

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp sample_model do
    {model, _} =
      @fixtures
      |> Path.join("sample.json")
      |> File.read!()
      |> Jason.decode!()
      |> Normalize.normalize()

    model
  end

  test "start_here is prewiring for the sample player" do
    analysis = Analyze.analyze(sample_model())
    assert Analyze.start_here(analysis).detector == :prewiring
  end

  test "start_here ignores high-severity context findings" do
    sh = Analyze.analyze(sample_model()) |> Analyze.start_here()
    assert sh.kind in Finding.actionable()
    assert sh.detector != :season_context
  end

  test "findings are ranked by severity, then confidence, then detector" do
    findings = Analyze.analyze(sample_model()).findings

    keys =
      Enum.map(
        findings,
        &{-&1.severity, -Finding.confidence_rank(&1.confidence), Atom.to_string(&1.detector)}
      )

    assert keys == Enum.sort(keys)
  end

  test "analysis is deterministic" do
    a = Analyze.analyze(sample_model())
    b = Analyze.analyze(sample_model())
    assert a.findings == b.findings
    assert a.tag_needs == b.tag_needs
  end

  test "the expected detectors fire on the sample" do
    fired = Analyze.analyze(sample_model()).fired

    for d <- [
          :prewiring,
          :trusted_untaken_shot,
          :season_context,
          :asymmetry,
          :practice_structure,
          :priority_alignment,
          :emotional_regulation,
          :confirmed_strength,
          :coach_identity,
          :cross_perspective
        ] do
      assert MapSet.member?(fired, d), "expected #{d} to fire"
    end
  end

  test "tag_needs are driven by gaps, not strengths" do
    needs = Analyze.analyze(sample_model()).tag_needs
    assert needs[SkillArea.awareness_dm()] > 0
    assert needs[SkillArea.shooting()] > 0
    assert Enum.all?(Map.values(needs), &(&1 > 0))
  end

  test "an empty model yields no findings and no start_here" do
    analysis = Analyze.analyze(%Eval{})
    assert analysis.findings == []
    assert Analyze.start_here(analysis) == nil
    assert analysis.tag_needs == %{}
  end
end
