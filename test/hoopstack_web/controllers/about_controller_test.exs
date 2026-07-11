defmodule HoopstackWeb.AboutControllerTest do
  use HoopstackWeb.ConnCase, async: true

  test "GET /about serves the Polish about page publicly (no auth)", %{conn: conn} do
    html = conn |> get(~p"/about") |> html_response(200)
    assert html =~ "O aplikacji"
    assert html =~ "Jak to działa"
    assert html =~ "Co robi trener"
    assert html =~ "Co robi zawodnik"
    assert html =~ "Parametry oceny"
    assert html =~ "/about/adaptation"
  end

  test "GET /about/adaptation serves the bonus drill note publicly", %{conn: conn} do
    html = conn |> get(~p"/about/adaptation") |> html_response(200)
    assert html =~ "Why the Live Cue Series is the right drill for this player"
    assert html =~ "Random cue"
    assert html =~ "wait, read, then decide"
  end
end
