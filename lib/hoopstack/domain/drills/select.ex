defmodule Hoopstack.Domain.Drills.WorkoutDrill do
  @moduledoc "A drill placed in a workout, paired with why it was chosen."

  alias Hoopstack.Domain.Drills.Drill
  @enforce_keys [:drill, :rationale]
  defstruct [:drill, :rationale]
  @type t :: %__MODULE__{drill: Drill.t(), rationale: binary}
end

defmodule Hoopstack.Domain.Drills.Workout do
  @moduledoc "A packed session: warm-up, middle block, and cool-down with a session focus."

  alias Hoopstack.Domain.Drills.WorkoutDrill
  @enforce_keys [:focus, :drills, :total_min]
  defstruct [:focus, :drills, :total_min]
  @type t :: %__MODULE__{focus: binary, drills: [WorkoutDrill.t()], total_min: integer}
end

defmodule Hoopstack.Domain.Drills.Select do
  @moduledoc "Pack a solo session from the findings. Reads tag_needs and fired only."

  alias Hoopstack.Domain.{Analysis, Analyze}
  alias Hoopstack.Domain.Detectors.Adaptation
  alias Hoopstack.Domain.Drills.{Drill, Library, Workout, WorkoutDrill}

  @middle_min 42
  @middle_max 52
  @min_drills 4
  @max_drills 6
  @tag_cap 2
  @address_bonus 2.0
  @default_focus "General development"
  @middle_kinds [:skill, :read, :conditioning]

  @spec score(Drill.t(), Analysis.t()) :: float
  def score(%Drill{} = drill, %Analysis{} = analysis) do
    tag_score =
      Enum.reduce(drill.skill_tags, 0.0, fn tag, acc ->
        acc + Map.get(analysis.tag_needs, tag, 0.0)
      end)

    bonus = @address_bonus * Enum.count(drill.addresses, &MapSet.member?(analysis.fired, &1))
    tag_score + bonus
  end

  @spec select(Analysis.t()) :: Workout.t()
  def select(%Analysis{} = analysis) do
    candidates =
      Library.all()
      |> Enum.filter(&(&1.players_needed == 1 and &1.kind in @middle_kinds))
      |> Enum.sort_by(fn d -> {-score(d, analysis), Atom.to_string(d.id)} end)

    seeded =
      if MapSet.size(MapSet.intersection(analysis.fired, MapSet.new(Adaptation.detectors()))) > 0 do
        Enum.find(candidates, &(&1.kind == :read))
      end

    acc0 =
      case seeded do
        nil -> %{chosen: [], tags: %{}, used: 0}
        d -> place(%{chosen: [], tags: %{}, used: 0}, d)
      end

    acc = greedy(candidates, acc0)
    acc = if length(acc.chosen) < @min_drills, do: relax(candidates, acc), else: acc

    chosen = Enum.reverse(acc.chosen)

    ordered =
      [Library.by_id(Library.warmup_id())] ++ chosen ++ [Library.by_id(Library.cooldown_id())]

    focus = if sh = Analyze.start_here(analysis), do: sh.headline, else: @default_focus

    %Workout{
      focus: focus,
      drills:
        Enum.map(ordered, fn d -> %WorkoutDrill{drill: d, rationale: rationale(d, analysis)} end),
      total_min: Enum.sum(Enum.map(ordered, & &1.duration_min))
    }
  end

  defp greedy(candidates, acc) do
    Enum.reduce_while(candidates, acc, fn drill, acc ->
      cond do
        length(acc.chosen) >= @max_drills or acc.used >= @middle_min -> {:halt, acc}
        already?(acc, drill) -> {:cont, acc}
        fits?(acc, drill, @tag_cap) -> {:cont, place(acc, drill)}
        true -> {:cont, acc}
      end
    end)
  end

  defp relax(candidates, acc) do
    Enum.reduce_while(candidates, acc, fn drill, acc ->
      cond do
        length(acc.chosen) >= @min_drills -> {:halt, acc}
        already?(acc, drill) -> {:cont, acc}
        acc.used + drill.duration_min <= @middle_max -> {:cont, place(acc, drill)}
        true -> {:cont, acc}
      end
    end)
  end

  defp already?(acc, drill), do: Enum.any?(acc.chosen, &(&1.id == drill.id))

  defp fits?(acc, drill, cap) do
    acc.used + drill.duration_min <= @middle_max and
      Enum.all?(drill.skill_tags, fn tag -> Map.get(acc.tags, tag.key, 0) < cap end)
  end

  defp place(acc, drill) do
    tags =
      Enum.reduce(drill.skill_tags, acc.tags, fn tag, t ->
        Map.update(t, tag.key, 1, &(&1 + 1))
      end)

    %{acc | chosen: [drill | acc.chosen], tags: tags, used: acc.used + drill.duration_min}
  end

  defp rationale(%Drill{} = drill, %Analysis{findings: findings}) do
    by_address = Enum.find(findings, fn f -> f.detector in drill.addresses end)
    by_tag = Enum.find(findings, fn f -> Enum.any?(f.skill_tags, &(&1 in drill.skill_tags)) end)

    cond do
      by_address -> by_address.headline
      by_tag -> by_tag.headline
      drill.kind == :warmup -> "Get the feet warm before anything is timed."
      drill.kind == :cooldown -> "Bring the heart rate down and keep the hips honest."
      true -> "Builds a base for this block."
    end
  end
end
