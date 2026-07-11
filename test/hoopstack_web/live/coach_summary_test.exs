defmodule HoopstackWeb.CoachSummaryTest do
  use HoopstackWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Hoopstack.Evaluations

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()
  defp log_in(conn), do: Plug.Test.init_test_session(conn, %{"coach_id" => 1})

  test "the sample summary renders start_here, a strength, and a gap", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    {:ok, _lv, html} = conn |> log_in() |> live(~p"/players/#{player.id}")

    # Start here — the highest-severity actionable finding.
    assert html =~ "He decides before he reads"
    # Work on first — a gap headline.
    assert html =~ "The shot the coach trusts is the one the player passes up"
    # Reconcile — the two forms disagree about the season.
    assert html =~ "different points in the season"
  end

  test "the share card links the adaptation note when the workout has the cue drill", %{
    conn: conn
  } do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    {:ok, _lv, html} = conn |> log_in() |> live(~p"/players/#{player.id}")
    assert html =~ "/about/adaptation"
    assert html =~ "Why this drill?"
  end

  test "the data-quality banner names the ignored field in human-readable form", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    {:ok, _lv, html} = conn |> log_in() |> live(~p"/players/#{player.id}")
    # The coach reads a humanized label, not the raw dotted path.
    assert html =~ "Coach evaluation · decision-making recent game note"
    refute html =~ "dm_recent_game_note"
  end

  test "dropping guard renders a visibly different summary", %{conn: conn} do
    {:ok, sample} = Evaluations.ingest(fixture("sample.json"))
    {:ok, guard} = Evaluations.ingest(fixture("guard.json"))

    {:ok, _lv, sample_html} = conn |> log_in() |> live(~p"/players/#{sample.id}")
    {:ok, _lv, guard_html} = conn |> log_in() |> live(~p"/players/#{guard.id}")

    assert sample_html =~ "He decides before he reads"
    refute guard_html =~ "He decides before he reads"
  end
end
