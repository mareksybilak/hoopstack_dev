defmodule Hoopstack.Domain.FindingTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Evidence, Finding}

  test "confidence is ranked for deterministic sorting" do
    assert Finding.confidence_rank(:high) > Finding.confidence_rank(:medium)
    assert Finding.confidence_rank(:medium) > Finding.confidence_rank(:low)
  end

  test "actionable kinds are gaps and asymmetries only" do
    assert Enum.sort(Finding.actionable()) == [:asymmetry, :gap]
    refute :context in Finding.actionable()
  end

  test "Evidence.new stringifies values" do
    assert Evidence.new("a.b", "Label", 8) == %Evidence{
             field_path: "a.b",
             label: "Label",
             value: "8"
           }
  end
end
