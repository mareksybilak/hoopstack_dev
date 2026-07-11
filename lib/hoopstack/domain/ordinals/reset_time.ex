defmodule Hoopstack.Domain.Ordinals.ResetTime do
  @moduledoc "A `ResetTime` label."

  use Hoopstack.Domain.Label,
    values: [
      immediately: ["immediately"],
      one_possession: ["one possession"],
      few_possessions: ["a few possessions", "few possessions"],
      rest_of_quarter: ["rest of quarter", "rest of the quarter"],
      rest_of_game: ["rest of game", "rest of the game"]
    ]
end
