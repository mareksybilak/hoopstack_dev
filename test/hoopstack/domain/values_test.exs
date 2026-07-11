defmodule Hoopstack.Domain.ValuesTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.{Scale, Values}

  describe "Scale.parse/1" do
    test "parses integer-looking strings because the sample sends strings" do
      assert Scale.parse("8") == {:ok, 8}
      assert Scale.parse(8) == {:ok, 8}
      assert Scale.parse(" 8 ") == {:ok, 8}
    end

    test "rejects out of range rather than clamping" do
      assert Scale.parse("47") == :error
      assert Scale.parse("0") == :error
      assert Scale.parse("11") == :error
    end

    test "rejects non-integers" do
      assert Scale.parse("very high") == :error
      assert Scale.parse("") == :error
      assert Scale.parse("7.5") == :error
      assert Scale.parse(7.5) == :error
      assert Scale.parse(true) == :error
    end
  end

  describe "normalize_key/1" do
    test "folds unicode, case, and whitespace" do
      assert Values.normalize_key("  Uses   IT  Occasionally ") == "uses it occasionally"

      assert Values.normalize_key("5+ workouts per week (5+ hours)") ==
               "5+ workouts per week (5+ hours)"
    end

    test "keeps the curly apostrophe intact" do
      assert Values.normalize_key("Strong that doesn't get bumped ") ==
               "strong that doesn't get bumped"
    end

    test "applies NFKC compatibility decomposition, not merely NFC" do
      # The ligature U+FB01 becomes "fi" under NFKC; NFC would leave it intact.
      assert Values.normalize_key("ﬁve") == "five"
    end
  end
end
