defmodule Hoopstack.Domain.Detectors.Adaptation do
  @moduledoc "The set of detectors whose firing forces a READ drill into the workout."
  def detectors, do: [:prewiring, :practice_structure]
end

defmodule Hoopstack.Domain.Detectors.Prewiring do
  @moduledoc "Flags when player and coach independently report pre-decided drive-move choices."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding, PlayerEvaluation, SkillArea}
  alias Hoopstack.Domain.Ordinals.{FatigueDrop, Frequency}

  @impl true
  def name, do: :prewiring

  @impl true
  def run(%Eval{
        player_eval: %PlayerEvaluation{dm_prewires_drive_move: %Frequency{} = pw} = pe,
        coach_eval: %CoachEvaluation{dm_prewired_choices: %Frequency{} = cw}
      }) do
    if Frequency.at_least?(pw, :sometimes) and Frequency.at_least?(cw, :sometimes) do
      evidence =
        [
          Evidence.new(
            "player.evaluation.dm_prewires_drive_move",
            "Pre-decides the drive move (player)",
            titleize(pw.name)
          ),
          Evidence.new(
            "coach.evaluation.dm_prewired_choices",
            "Makes pre-wired choices (coach)",
            titleize(cw.name)
          )
        ]
        |> maybe_fatigue(pe.area_read_fatigue_drop)
        |> maybe(
          pe.area_read_late_clock_trust,
          "player.evaluation.area_read_late_clock_trust",
          "Trust late in the shot clock"
        )
        |> maybe(
          pe.area_cs_drop_conditions,
          "player.evaluation.area_cs_drop_conditions",
          "Catch-and-shoot gets worse when"
        )

      [
        %Finding{
          detector: :prewiring,
          kind: :gap,
          skill_tags: [SkillArea.awareness_dm()],
          severity: 90,
          confidence: :high,
          headline: "He decides before he reads",
          detail:
            "Player and coach independently report pre-decided choices. Training that removes " <>
              "the option to pre-decide is the highest-leverage change available.",
          evidence: evidence
        }
      ]
    else
      []
    end
  end

  def run(%Eval{}), do: []

  defp maybe_fatigue(evidence, %FatigueDrop{} = f) do
    if FatigueDrop.at_least?(f, :moderate),
      do:
        evidence ++
          [
            Evidence.new(
              "player.evaluation.area_read_fatigue_drop",
              "Reads degrade with fatigue",
              titleize(f.name)
            )
          ],
      else: evidence
  end

  defp maybe_fatigue(evidence, _), do: evidence

  defp maybe(evidence, :unanswered, _path, _label), do: evidence
  defp maybe(evidence, value, path, label), do: evidence ++ [Evidence.new(path, label, value)]

  defp titleize(name), do: name |> Atom.to_string() |> String.capitalize()
end
