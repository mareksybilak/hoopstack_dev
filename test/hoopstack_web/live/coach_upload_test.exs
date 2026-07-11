defmodule HoopstackWeb.CoachUploadTest do
  use HoopstackWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Hoopstack.Evaluations

  @fixtures Path.expand("../../support/fixtures", __DIR__)
  defp fixture(name), do: @fixtures |> Path.join(name) |> File.read!()
  defp log_in(conn), do: Plug.Test.init_test_session(conn, %{"coach_id" => 1})

  defp drop(lv, filename, content) do
    input =
      file_input(lv, "#dropzone-form", :eval, [
        %{name: filename, content: content, type: "application/json"}
      ])

    render_upload(input, filename)
  end

  test "a valid drop navigates to the new player", %{conn: conn} do
    {:ok, lv, _} = conn |> log_in() |> live(~p"/")
    drop(lv, "sample.json", fixture("sample.json"))

    assert_redirect(lv, ~p"/players/#{player_id_of_only_player()}")
  end

  test "a malformed drop flashes the reject message and keeps the current player", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    {:ok, lv, _} = conn |> log_in() |> live(~p"/players/#{player.id}")

    drop(lv, "bad.json", ~s({"team":))
    html = render(lv)

    assert html =~ "doesn&#39;t look like a hoopstack" or html =~ "not valid JSON"
    # The previous player's SUMMARY is still on screen (no navigation happened). Assert a
    # summary-only marker — the start-here headline — not the position, which also appears
    # in the always-rendered rail and would pass even if navigation had occurred.
    assert html =~ "He decides before he reads"
  end

  test "the share card shows the share url and a QR svg", %{conn: conn} do
    {:ok, player} = Evaluations.ingest(fixture("sample.json"))
    Application.put_env(:hoopstack, :public_base_url, "https://hoopstack.example.com")

    {:ok, _lv, html} = conn |> log_in() |> live(~p"/players/#{player.id}")

    assert html =~ "/w/#{player.share_token}"
    assert html =~ "<svg"
  end

  defp player_id_of_only_player, do: Evaluations.list_players() |> hd() |> Map.get(:id)
end
