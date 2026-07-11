defmodule Hoopstack.Domain.Ordinals.Position do
  @moduledoc "A `Position` label (token-bounded)."

  use Hoopstack.Domain.Label,
    match: :token,
    values: [pg: ["pg"], sg: ["sg"], sf: ["sf"], pf: ["pf"], c: ["c"]]
end
