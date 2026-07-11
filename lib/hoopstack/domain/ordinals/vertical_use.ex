defmodule Hoopstack.Domain.Ordinals.VerticalUse do
  @moduledoc "A `VerticalUse` label."

  use Hoopstack.Domain.Label,
    values: [
      rarely: ["rarely uses it"],
      occasionally: ["uses it occasionally"],
      often: ["uses it often"],
      elite_leaper: ["elite leaper"]
    ]
end
