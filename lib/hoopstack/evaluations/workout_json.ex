defmodule Hoopstack.Evaluations.WorkoutJson do
  @moduledoc "The one serializer: a domain Workout struct to the wire map Flutter consumes."

  alias Hoopstack.Domain.Drills.Library
  alias Hoopstack.Domain.Drills.Workout

  @spec to_map(Workout.t()) :: map
  def to_map(%Workout{focus: focus, total_min: total, drills: drills}) do
    %{
      focus: focus,
      total_min: total,
      drills: Enum.map(drills, &drill_to_map/1)
    }
  end

  defp drill_to_map(%{drill: drill, rationale: rationale}) do
    %{
      id: Atom.to_string(drill.id),
      name: drill.name,
      description: drill.description,
      duration_min: drill.duration_min,
      players_needed: drill.players_needed,
      kind: Atom.to_string(drill.kind),
      rationale: rationale,
      # Part of the contract, not a convenience: Flutter branches on it to run the
      # Live Cue Series runtime instead of a plain timer.
      is_cue_drill: drill.id == Library.cue_drill_id()
    }
  end
end
