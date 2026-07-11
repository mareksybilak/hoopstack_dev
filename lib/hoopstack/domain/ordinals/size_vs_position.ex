defmodule Hoopstack.Domain.Ordinals.SizeVsPosition do
  @moduledoc "A `SizeVsPosition` label."

  use Hoopstack.Domain.Label,
    values: [
      undersized: ["undersized"],
      average: ["average"],
      big: ["big"],
      elite: ["elite"]
    ]
end
