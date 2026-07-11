defmodule Hoopstack.Domain.OrdinalsTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.Ordinals.{
    FatigueDrop,
    Frequency,
    MakeRange,
    Position,
    ResetTime,
    SeasonContext,
    SizeVsPosition,
    VerticalUse,
    WorkoutCommitment
  }

  test "frequency is ranked so detectors can compare perspectives" do
    assert Frequency.at_least?(%Frequency{name: :often}, :sometimes)
    assert Frequency.rank(%Frequency{name: :always}) == 4
    assert Frequency.rank(%Frequency{name: :never}) == 0
  end

  test "the two sample season labels resolve and disagree" do
    assert SeasonContext.from_label("Offseason - full development window, no competition") ==
             {:ok, %SeasonContext{name: :offseason}}

    assert SeasonContext.from_label("I'm preparing for a season starting soon") ==
             {:ok, %SeasonContext{name: :pre_season}}
  end

  test "longest alias wins so 'uses it often' beats 'uses it'" do
    assert VerticalUse.from_label("Uses it occasionally") ==
             {:ok, %VerticalUse{name: :occasionally}}

    assert VerticalUse.from_label("Uses it often") == {:ok, %VerticalUse{name: :often}}
    assert VerticalUse.from_label("Elite leaper") == {:ok, %VerticalUse{name: :elite_leaper}}
  end

  test "workout commitment tolerates the parenthetical" do
    assert WorkoutCommitment.from_label("5+ workouts per week (5+ hours)") ==
             {:ok, %WorkoutCommitment{name: :five_plus}}

    assert WorkoutCommitment.from_label("1-2 workouts per week") ==
             {:ok, %WorkoutCommitment{name: :one_two}}
  end

  test "sample labels resolve across types" do
    assert Position.from_label("PF") == {:ok, %Position{name: :pf}}
    assert Frequency.from_label("Sometimes") == {:ok, %Frequency{name: :sometimes}}
    assert MakeRange.from_label("20-40%") == {:ok, %MakeRange{name: :r20_40}}
    assert ResetTime.from_label("One possession") == {:ok, %ResetTime{name: :one_possession}}
    assert FatigueDrop.from_label("Moderate") == {:ok, %FatigueDrop{name: :moderate}}
    assert SizeVsPosition.from_label("Average") == {:ok, %SizeVsPosition{name: :average}}
  end

  test "Position matches on token boundaries (regression: the substring 'c' bug)" do
    assert Position.from_label("C") == {:ok, %Position{name: :c}}
    assert Position.from_label("Coach") == :error
    assert Position.from_label("Center") == :error
    assert Position.from_label("Combo guard") == :error
  end

  test "unknown label returns :error, never a default" do
    assert Frequency.from_label("very high") == :error
    assert SeasonContext.from_label("") == :error
  end
end
