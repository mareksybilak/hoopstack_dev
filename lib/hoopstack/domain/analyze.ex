defmodule Hoopstack.Domain.Analysis do
  @moduledoc """
  The result of running all detectors over an `Eval`: the ranked findings,
  the per-tag need scores, and the set of detectors that fired.
  """
  alias Hoopstack.Domain.{Finding, SkillArea}

  defstruct findings: [], tag_needs: %{}, fired: MapSet.new()

  @type t :: %__MODULE__{
          findings: [Finding.t()],
          tag_needs: %{SkillArea.t() => float},
          fired: MapSet.t(atom)
        }
end

defmodule Hoopstack.Domain.Analyze do
  @moduledoc """
  Runs every detector over an `Eval`, ranks the resulting findings in a total
  order, and derives `tag_needs` and `start_here` from that ranking.
  """
  alias Hoopstack.Domain.{Analysis, Eval, Finding}

  alias Hoopstack.Domain.Detectors.{
    Asymmetry,
    CoachIdentity,
    ConfirmedStrength,
    CrossPerspective,
    EmotionalRegulation,
    PracticeStructure,
    Prewiring,
    PriorityAlignment,
    SeasonContext,
    TrustedUntakenShot
  }

  # Explicit, sorted by name/0 at compile time (E5): no import-time mutable registry.
  @detectors [
               Asymmetry,
               CoachIdentity,
               ConfirmedStrength,
               CrossPerspective,
               EmotionalRegulation,
               PracticeStructure,
               PriorityAlignment,
               Prewiring,
               SeasonContext,
               TrustedUntakenShot
             ]
             |> Enum.sort_by(& &1.name())

  @need_kinds [:conflict, :gap, :asymmetry]

  @spec analyze(Eval.t()) :: Analysis.t()
  def analyze(%Eval{} = model) do
    ranked =
      @detectors
      |> Enum.flat_map(& &1.run(model))
      |> Enum.sort_by(fn f ->
        {-f.severity, -Finding.confidence_rank(f.confidence), Atom.to_string(f.detector)}
      end)

    %Analysis{
      findings: ranked,
      tag_needs: tag_needs(ranked),
      fired: MapSet.new(ranked, & &1.detector)
    }
  end

  @spec start_here(Analysis.t()) :: Finding.t() | nil
  def start_here(%Analysis{findings: findings}) do
    Enum.find(findings, fn f -> f.kind in Finding.actionable() end)
  end

  defp tag_needs(findings) do
    findings
    |> Enum.filter(&(&1.kind in @need_kinds))
    |> Enum.reduce(%{}, &add_tag_needs/2)
  end

  defp add_tag_needs(finding, acc) do
    finding.skill_tags
    |> Enum.filter(& &1.known?)
    |> Enum.reduce(acc, fn tag, acc ->
      Map.update(acc, tag, finding.severity / 100.0, &(&1 + finding.severity / 100.0))
    end)
  end
end
