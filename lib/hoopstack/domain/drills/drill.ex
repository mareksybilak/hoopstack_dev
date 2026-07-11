defmodule Hoopstack.Domain.Drills.Drill do
  @moduledoc """
  A single drill: what it trains, who it needs, and which detector findings
  it addresses.
  """

  alias Hoopstack.Domain.SkillArea

  @enforce_keys [:id, :name, :description, :players_needed, :duration_min, :kind]
  defstruct [
    :id,
    :name,
    :description,
    :players_needed,
    :duration_min,
    :kind,
    skill_tags: [],
    addresses: []
  ]

  @type kind :: :warmup | :skill | :read | :conditioning | :cooldown
  @type t :: %__MODULE__{
          id: atom,
          name: binary,
          description: binary,
          players_needed: pos_integer,
          duration_min: pos_integer,
          skill_tags: [SkillArea.t()],
          addresses: [atom],
          kind: kind
        }
end
