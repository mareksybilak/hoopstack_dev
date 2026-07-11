defmodule Hoopstack.Domain.Ordinals.SeasonContext do
  @moduledoc "A `SeasonContext` label."

  use Hoopstack.Domain.Label,
    values: [
      in_season: ["in-season", "in season"],
      pre_season: ["preparing for a season", "preparing for season", "pre-season"],
      offseason: ["offseason", "off-season"],
      post_season: ["post-season", "postseason"]
    ]
end
