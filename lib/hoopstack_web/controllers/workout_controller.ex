defmodule HoopstackWeb.WorkoutController do
  use HoopstackWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias Hoopstack.Evaluations
  alias HoopstackWeb.Schemas.{ErrorResponse, WorkoutResponse}

  tags(["workout"])

  operation(:show,
    summary: "Fetch a player's workout by share token",
    parameters: [
      share_token: [in: :path, description: "Opaque share token", type: :string, required: true]
    ],
    responses: [
      ok: {"The workout", "application/json", WorkoutResponse},
      not_found: {"Unknown token", "application/json", ErrorResponse}
    ]
  )

  def show(conn, %{"share_token" => token}) do
    case Evaluations.workout_for(token) do
      {:ok, workout} -> json(conn, workout)
      :not_found -> conn |> put_status(:not_found) |> json(%{error: "Not found."})
    end
  end
end
