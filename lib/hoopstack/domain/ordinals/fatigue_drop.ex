defmodule Hoopstack.Domain.Ordinals.FatigueDrop do
  @moduledoc "A ranked `FatigueDrop` label."

  use Hoopstack.Domain.Ordinal,
    values: [
      none: {0, ["none"]},
      mild: {1, ["mild"]},
      moderate: {2, ["moderate"]},
      severe: {3, ["severe"]}
    ]
end
