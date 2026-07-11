defmodule Hoopstack.Domain.Drills.SelectTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Analysis, Analyze, Normalize, SkillArea}
  alias Hoopstack.Domain.Drills.{Library, Select}

  @fixtures Path.expand("../../../support/fixtures", __DIR__)
  defp sample_analysis do
    {model, _} =
      @fixtures
      |> Path.join("sample.json")
      |> File.read!()
      |> Jason.decode!()
      |> Normalize.normalize()

    Analyze.analyze(model)
  end

  test "the workout is bracketed by warm-up and cool-down" do
    w = Select.select(sample_analysis())
    assert hd(w.drills).drill.id == Library.warmup_id()
    assert List.last(w.drills).drill.id == Library.cooldown_id()
  end

  test "total duration lands in the 55–65 minute window" do
    w = Select.select(sample_analysis())
    assert w.total_min in 55..65
    assert w.total_min == Enum.sum(Enum.map(w.drills, & &1.drill.duration_min))
  end

  test "the middle holds four to six drills, all solo" do
    w = Select.select(sample_analysis())
    middle = Enum.slice(w.drills, 1..-2//1)
    assert length(middle) in 4..6
    assert Enum.all?(w.drills, &(&1.drill.players_needed == 1))
  end

  test "the adaptation drill is present when prewiring fired" do
    ids = Select.select(sample_analysis()).drills |> Enum.map(& &1.drill.id)
    assert :live_cue_series in ids
  end

  test "live_cue_series outscores the read drill it ties with on tags" do
    a = sample_analysis()

    assert Select.score(Library.by_id(:live_cue_series), a) >
             Select.score(Library.by_id(:late_clock_decisions), a)
  end

  test "no read drill is forced when no adaptation detector fired" do
    a = %Analysis{tag_needs: %{SkillArea.defense_on_ball() => 1.0}, fired: MapSet.new()}
    refute :live_cue_series in (Select.select(a).drills |> Enum.map(& &1.drill.id))
  end

  test "the tag cap allows at most two drills per skill tag" do
    w = Select.select(sample_analysis())

    counts =
      w.drills
      |> Enum.slice(1..-2//1)
      |> Enum.flat_map(& &1.drill.skill_tags)
      |> Enum.frequencies_by(& &1.key)

    assert Enum.all?(Map.values(counts), &(&1 <= 2)), inspect(counts)
  end

  test "selection is deterministic" do
    a = sample_analysis()
    ids = fn -> Select.select(a).drills |> Enum.map(& &1.drill.id) end
    assert ids.() == ids.()
  end

  test "focus comes from start_here; a needless analysis still yields a valid session" do
    a = sample_analysis()
    assert Select.select(a).focus == Analyze.start_here(a).headline

    empty = Select.select(%Analysis{})
    assert empty.total_min in 55..65
    assert length(Enum.slice(empty.drills, 1..-2//1)) in 4..6
    assert empty.focus == "General development"
  end
end
