defmodule HoopstackWeb.Schemas.WorkoutResponse do
  @moduledoc "The OpenAPI schema for the workout JSON returned by GET /api/workout/:share_token."

  require OpenApiSpex

  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "WorkoutResponse",
    type: :object,
    properties: %{
      focus: %Schema{type: :string},
      total_min: %Schema{type: :integer},
      drills: %Schema{
        type: :array,
        items: %Schema{
          type: :object,
          properties: %{
            id: %Schema{type: :string},
            name: %Schema{type: :string},
            description: %Schema{type: :string},
            duration_min: %Schema{type: :integer},
            players_needed: %Schema{type: :integer},
            kind: %Schema{type: :string},
            rationale: %Schema{type: :string},
            is_cue_drill: %Schema{type: :boolean}
          },
          required: [
            :id,
            :name,
            :description,
            :duration_min,
            :players_needed,
            :kind,
            :rationale,
            :is_cue_drill
          ]
        }
      }
    },
    required: [:focus, :total_min, :drills]
  })
end

defmodule HoopstackWeb.Schemas.ErrorResponse do
  @moduledoc "The OpenAPI schema for a generic {\"error\": string} JSON error body."

  require OpenApiSpex

  alias OpenApiSpex.Schema

  OpenApiSpex.schema(%{
    title: "ErrorResponse",
    type: :object,
    properties: %{error: %Schema{type: :string}},
    required: [:error]
  })
end
