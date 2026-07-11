defmodule Hoopstack.Domain.MacrosTest do
  use ExUnit.Case, async: true

  defmodule Season do
    use Hoopstack.Domain.Label,
      values: [
        in_season: ["in-season", "in season"],
        pre_season: ["preparing for a season", "pre-season"],
        offseason: ["offseason", "off-season"]
      ]
  end

  defmodule Pos do
    use Hoopstack.Domain.Label,
      match: :token,
      values: [pg: ["pg"], c: ["c"], pf: ["pf"]]
  end

  defmodule Freq do
    use Hoopstack.Domain.Ordinal,
      values: [never: {0, ["never"]}, sometimes: {2, ["sometimes"]}, always: {4, ["always"]}]
  end

  defmodule Vert do
    use Hoopstack.Domain.Ordinal,
      values: [rarely: {0, ["rarely uses it"]}, often: {2, ["uses it often"]}]
  end

  test "from_label matches by normalized substring, never equality" do
    assert Season.from_label("Offseason - full development window, no competition") ==
             {:ok, %Season{name: :offseason}}

    assert Season.from_label("I'm preparing for a season starting soon") ==
             {:ok, %Season{name: :pre_season}}
  end

  test "from_label returns :error, never nil, on no match" do
    assert Season.from_label("whatever") == :error
    assert Season.from_label("") == :error
  end

  test "token matching stops 'c' from swallowing 'Coach' and 'Center'" do
    assert Pos.from_label("PG") == {:ok, %Pos{name: :pg}}
    assert Pos.from_label("C") == {:ok, %Pos{name: :c}}
    assert Pos.from_label("Coach") == :error
    assert Pos.from_label("Center") == :error
    assert Pos.from_label("Combo guard") == :error
  end

  test "at_least?/at_most? compare within a type" do
    s = %Freq{name: :sometimes}
    assert Freq.at_least?(s, :sometimes)
    refute Freq.at_least?(s, :always)
    assert Freq.at_most?(s, :always)
    assert Freq.compare(%Freq{name: :never}, %Freq{name: :always}) == :lt
  end

  test "a foreign struct raises rather than comparing silently" do
    assert_raise FunctionClauseError, fn ->
      Freq.at_least?(%Vert{name: :rarely}, :sometimes)
    end
  end

  test "an unknown threshold name raises" do
    assert_raise FunctionClauseError, fn ->
      Freq.at_least?(%Freq{name: :sometimes}, :nonsense)
    end
  end
end
