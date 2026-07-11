defmodule Hoopstack.Domain.Ordinals.MakeRange do
  @moduledoc "A ranked `MakeRange` label."

  use Hoopstack.Domain.Ordinal,
    values: [
      r0_20: {0, ["0-20%", "0-20"]},
      r20_40: {1, ["20-40%", "20-40"]},
      r40_60: {2, ["40-60%", "40-60"]},
      r60_80: {3, ["60-80%", "60-80"]},
      r80_100: {4, ["80-100%", "80-100"]}
    ]
end
