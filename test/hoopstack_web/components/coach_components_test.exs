defmodule HoopstackWeb.CoachComponentsTest do
  use HoopstackWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import HoopstackWeb.CoachComponents

  alias Hoopstack.Domain.{Evidence, Finding}

  defp render_component_html(fun, assigns) do
    render_component(fun, assigns)
  end

  test "scale_bar renders the two evidence values it reads" do
    finding = %Finding{
      detector: :cross_perspective,
      kind: :agreement,
      severity: 10,
      confidence: :high,
      headline: "Compete level",
      detail: "Player 9, coach 9.",
      evidence: [
        Evidence.new("a", "Compete (player)", 9),
        Evidence.new("b", "Compete (coach)", 9)
      ]
    }

    html = render_component_html(&scale_bar/1, %{finding: finding})
    assert html =~ "Compete level"
    assert html =~ "9"
  end

  test "finding_card renders the headline and hides the evidence behind a Why toggle" do
    finding = %Finding{
      detector: :asymmetry,
      kind: :asymmetry,
      severity: 65,
      confidence: :high,
      headline: "Pull-up is one-handed",
      detail: "A 3-point spread.",
      evidence: [Evidence.new("p.otd_right", "Pull-up going right", 4)]
    }

    html = render_component_html(&finding_card/1, %{finding: finding})
    assert html =~ "Pull-up is one-handed"
    assert html =~ "Why"
    # the evidence label is present in the DOM (hidden by JS, still rendered)
    assert html =~ "Pull-up going right"
  end

  test "data_quality renders each issue message" do
    issues = [
      %Hoopstack.Domain.Issue{
        field_path: "coach.evaluation.dm_recent_game_note",
        raw_value: "NA",
        action: :unanswered,
        message: "Coach evaluation · decision-making recent game note was left blank."
      }
    ]

    html = render_component_html(&data_quality/1, %{issues: issues})
    assert html =~ "decision-making recent game note was left blank"
  end
end
