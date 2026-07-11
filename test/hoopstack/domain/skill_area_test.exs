defmodule Hoopstack.Domain.SkillAreaTest do
  use ExUnit.Case, async: true

  alias Hoopstack.Domain.SkillArea

  test "taxonomy labels from the sample resolve" do
    assert SkillArea.from_label("SHOOTING (Game-functional)") == SkillArea.shooting()
    assert SkillArea.from_label("BALL CONTROL & DRIBBLING") == SkillArea.ball_control()
    assert SkillArea.from_label("DEFENSE (On-ball)") == SkillArea.defense_on_ball()
    assert SkillArea.from_label("FINISHING") == SkillArea.finishing()
    assert SkillArea.from_label("AWARENESS & DECISION-MAKING") == SkillArea.awareness_dm()
  end

  test "an unknown label is retained for display but marked unknown" do
    area = SkillArea.from_label("UNDERWATER BASKET WEAVING")
    assert area.known? == false
    assert area.label == "UNDERWATER BASKET WEAVING"
    assert area != SkillArea.shooting()
  end

  test "known areas are the five taxonomy entries" do
    assert length(SkillArea.known_areas()) == 5
    assert SkillArea.shooting() in SkillArea.known_areas()
  end
end
