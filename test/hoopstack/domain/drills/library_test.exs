defmodule Hoopstack.Domain.Drills.LibraryTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.Drills.Library
  alias Hoopstack.Domain.SkillArea

  test "the library has a workable number of drills with unique ids" do
    assert length(Library.all()) >= 14
    ids = Enum.map(Library.all(), & &1.id)
    assert length(ids) == length(Enum.uniq(ids))
  end

  test "the fixed bracket drills exist with the planned durations" do
    assert Library.by_id(Library.warmup_id()).duration_min == 8
    assert Library.by_id(Library.warmup_id()).kind == :warmup
    assert Library.by_id(Library.cooldown_id()).duration_min == 5
    assert Library.by_id(Library.cooldown_id()).kind == :cooldown
  end

  test "the adaptation drill exists, is solo, and addresses both adaptation detectors" do
    d = Library.by_id(:live_cue_series)
    assert d.kind == :read
    assert d.players_needed == 1
    assert d.duration_min == 12
    assert :prewiring in d.addresses
    assert :practice_structure in d.addresses
  end

  test "late_clock_decisions addresses prewiring only (regression: must not tie live_cue_series)" do
    assert Library.by_id(:late_clock_decisions).addresses == [:prewiring]
  end

  test "the library contains multi-player drills for future team sessions" do
    assert Enum.any?(Library.all(), &(&1.players_needed > 1))
  end

  test "every drill tag is a known skill area" do
    known = SkillArea.known_areas()

    for drill <- Library.all(), tag <- drill.skill_tags do
      assert tag in known, "#{drill.id} carries unknown tag #{inspect(tag)}"
    end
  end
end
