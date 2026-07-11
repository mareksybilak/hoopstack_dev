defmodule Hoopstack.Domain.SkillArea do
  @moduledoc """
  A skill taxonomy entry. Unknown labels are preserved for display but flagged
  `known?: false`, so they show in the coach's priority list yet never match a
  drill tag.
  """

  alias Hoopstack.Domain.Values

  @enforce_keys [:key, :label, :known?]
  defstruct [:key, :label, :known?]

  @type t :: %__MODULE__{key: binary, label: binary, known?: boolean}

  def shooting,
    do: %__MODULE__{key: "shooting", label: "SHOOTING (Game-functional)", known?: true}

  def ball_control,
    do: %__MODULE__{key: "ball_control", label: "BALL CONTROL & DRIBBLING", known?: true}

  def defense_on_ball,
    do: %__MODULE__{key: "defense_on_ball", label: "DEFENSE (On-ball)", known?: true}

  def finishing, do: %__MODULE__{key: "finishing", label: "FINISHING", known?: true}

  def awareness_dm,
    do: %__MODULE__{key: "awareness_dm", label: "AWARENESS & DECISION-MAKING", known?: true}

  @spec known_areas() :: [t]
  def known_areas,
    do: [shooting(), ball_control(), defense_on_ball(), finishing(), awareness_dm()]

  # alias substring => builder, longest alias first (deterministic)
  @aliases [
    {"decision-making", :awareness_dm},
    {"ball control", :ball_control},
    {"dribbling", :ball_control},
    {"finishing", :finishing},
    {"awareness", :awareness_dm},
    {"shooting", :shooting},
    {"defense", :defense_on_ball}
  ]

  @sorted_aliases Enum.sort_by(@aliases, fn {a, _} -> {-String.length(a), a} end)

  @spec from_label(binary) :: t
  def from_label(raw) when is_binary(raw) do
    key = Values.normalize_key(raw)

    Enum.find_value(@sorted_aliases, other(String.trim(raw)), fn {alias, builder} ->
      if String.contains?(key, alias), do: apply(__MODULE__, builder, []), else: false
    end)
  end

  defp other(label) do
    %__MODULE__{
      key: "other:" <> Values.normalize_key(label),
      label: label,
      known?: false
    }
  end
end
