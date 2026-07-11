defmodule HoopstackWeb.ErrorHTMLTest do
  use HoopstackWeb.ConnCase, async: true

  # Bring render_to_string/4 for testing custom views
  import Phoenix.Template, only: [render_to_string: 4]

  test "renders 404.html" do
    assert render_to_string(HoopstackWeb.ErrorHTML, "404", "html", []) == "Not Found"
  end

  test "renders 500.html" do
    assert render_to_string(HoopstackWeb.ErrorHTML, "500", "html", []) == "Internal Server Error"
  end
end
