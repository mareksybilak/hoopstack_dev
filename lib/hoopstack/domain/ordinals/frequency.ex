defmodule Hoopstack.Domain.Ordinals.Frequency do
  @moduledoc "A ranked `Frequency` label."

  use Hoopstack.Domain.Ordinal,
    values: [
      never: {0, ["never"]},
      rarely: {1, ["rarely"]},
      sometimes: {2, ["sometimes"]},
      often: {3, ["often"]},
      always: {4, ["always"]}
    ]
end
