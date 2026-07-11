defmodule Hoopstack.Domain.Ordinals.WorkoutCommitment do
  @moduledoc "A `WorkoutCommitment` label."

  use Hoopstack.Domain.Label,
    values: [one_two: ["1-2"], three_four: ["3-4"], five_plus: ["5+"]]
end
