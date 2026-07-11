defmodule Hoopstack.Domain.Detectors.EmotionalRegulation do
  @moduledoc "Flags when emotion affects shot choice and the coach rates control lower than the player does."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding, PlayerEvaluation}
  alias Hoopstack.Domain.Ordinals.Frequency

  @impl true
  def name, do: :emotional_regulation

  @impl true
  def run(%Eval{
        player_eval:
          %PlayerEvaluation{
            mind_affects_shot_choice: %Frequency{} = affects,
            mind_self_belief: sb
          } = pe,
        coach_eval: %CoachEvaluation{mind_emotion_control: cc}
      })
      when is_integer(sb) and is_integer(cc) do
    if Frequency.at_least?(affects, :sometimes) and cc < sb do
      evidence =
        [
          Evidence.new(
            "player.evaluation.mind_affects_shot_choice",
            "Emotion affects shot choice",
            titleize(affects.name)
          ),
          Evidence.new("player.evaluation.mind_self_belief", "Emotional control (player)", sb),
          Evidence.new("coach.evaluation.mind_emotion_control", "Emotional control (coach)", cc)
        ]
        |> maybe(
          pe.mind_two_error_reaction,
          "player.evaluation.mind_two_error_reaction",
          "After two errors"
        )

      [
        %Finding{
          detector: :emotional_regulation,
          kind: :gap,
          skill_tags: [],
          severity: 45,
          confidence: :medium,
          headline: "Emotion is shaping shot selection, and the coach sees it more than he does",
          detail: "Hesitation on open looks has two independent causes. This is the second one.",
          evidence: evidence
        }
      ]
    else
      []
    end
  end

  def run(%Eval{}), do: []

  defp maybe(evidence, :unanswered, _path, _label), do: evidence
  defp maybe(evidence, value, path, label), do: evidence ++ [Evidence.new(path, label, value)]

  defp titleize(name), do: name |> Atom.to_string() |> String.capitalize()
end

defmodule Hoopstack.Domain.Detectors.ConfirmedStrength do
  @moduledoc "Flags matched player/coach fields both scored eight or above as confirmed strengths."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding, PlayerEvaluation}

  # {label, player field, coach field}
  @pairs [
    {"Defensive motor", :area_def_stance_full_poss, :skill_def_motor},
    {"Compete level", :role_self_belief, :mind_compete_level},
    {"Role grasp", :role_clarity_score, :role_grasp_score},
    {"Finishing through contact", :area_finish_through_contact, :skill_finish_vs_length}
  ]

  @impl true
  def name, do: :confirmed_strength

  @impl true
  def run(%Eval{player_eval: %PlayerEvaluation{} = pe, coach_eval: %CoachEvaluation{} = ce}) do
    Enum.flat_map(@pairs, fn {label, pf, cf} ->
      with p when is_integer(p) <- Map.fetch!(pe, pf),
           c when is_integer(c) <- Map.fetch!(ce, cf),
           true <- p >= 8 and c >= 8 do
        [
          %Finding{
            detector: :confirmed_strength,
            kind: :strength,
            skill_tags: [],
            severity: 15,
            confidence: :high,
            headline: "#{label}: confirmed by both",
            detail: "Player #{p}, coach #{c}. Build on it.",
            evidence: [
              Evidence.new("player.evaluation.#{pf}", "#{label} (player)", p),
              Evidence.new("coach.evaluation.#{cf}", "#{label} (coach)", c)
            ]
          }
        ]
      else
        _ -> []
      end
    end)
  end

  def run(%Eval{}), do: []
end

defmodule Hoopstack.Domain.Detectors.CoachIdentity do
  @moduledoc """
  The sole free-text-only detector. Exempt from the "no findings from free text"
  rule because it attributes a statement rather than asserting a fact: severity 0,
  no skill tags, no influence on selection.
  """
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding}

  @impl true
  def name, do: :coach_identity

  @impl true
  def run(%Eval{coach_eval: %CoachEvaluation{mind_growth_note: note}}) when is_binary(note) do
    if String.trim(note) == "" do
      []
    else
      [
        %Finding{
          detector: :coach_identity,
          kind: :context,
          skill_tags: [],
          severity: 0,
          confidence: :high,
          headline: "Where the coach says this player is going",
          detail: note,
          evidence: [
            Evidence.new("coach.evaluation.mind_growth_note", "Coach's growth note", note)
          ]
        }
      ]
    end
  end

  def run(%Eval{}), do: []
end
