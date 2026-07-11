defmodule HoopstackWeb.AboutController do
  @moduledoc "Serves the public Polish 'about the app' page linked from the coach rail."
  use HoopstackWeb, :controller

  def show(conn, _params) do
    render(conn, :show)
  end

  def adaptation(conn, _params) do
    render(conn, :adaptation)
  end
end
