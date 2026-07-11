defmodule Hoopstack.Domain.Detectors.Asymmetry do
  @moduledoc "Flags a per-pair left/right or contact/length skill gap past a pair-specific threshold."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{Eval, Evidence, Finding, PlayerEvaluation, SkillArea}

  # {headline, left field, left label, right field, right label, tag builder, min_delta}
  # Thresholds differ per pair on purpose (spec + oracle): a 3-point L/R split is what a
  # scout exploits; a 2-point contact/length split already tells you which finish he avoids.
  defp pairs do
    [
      {"Pull-up is one-handed", :area_otd_pullup_right, "Pull-up going right",
       :area_otd_pullup_left, "Pull-up going left", SkillArea.shooting(), 3},
      {"Finishing depends on contact, not length", :area_finish_through_contact,
       "Finishing through contact", :area_finish_vs_length, "Finishing vs length",
       SkillArea.finishing(), 2}
    ]
  end

  @impl true
  def name, do: :asymmetry

  @impl true
  def run(%Eval{player_eval: %PlayerEvaluation{} = pe}) do
    Enum.flat_map(pairs(), fn {_headline, lf, _ll, rf, _rl, _tag, min_delta} = pair ->
      with l when is_integer(l) <- Map.fetch!(pe, lf),
           r when is_integer(r) <- Map.fetch!(pe, rf),
           delta = abs(l - r),
           true <- delta >= min_delta do
        finding_for(pair, l, r, delta)
      else
        _ -> []
      end
    end)
  end

  def run(%Eval{}), do: []

  defp finding_for({headline, lf, ll, rf, rl, tag, _min_delta}, l, r, delta) do
    weaker = if l < r, do: ll, else: rl

    [
      %Finding{
        detector: :asymmetry,
        kind: :asymmetry,
        skill_tags: [tag],
        severity: 50 + 5 * delta,
        confidence: :high,
        headline: headline,
        detail:
          "A #{delta}-point spread. A defender who scouts this will force him into #{String.downcase(weaker)}.",
        evidence: [
          Evidence.new("player.evaluation.#{lf}", ll, l),
          Evidence.new("player.evaluation.#{rf}", rl, r)
        ]
      }
    ]
  end
end

defmodule Hoopstack.Domain.Detectors.PracticeStructure do
  @moduledoc "Flags high practice volume paired with a low share of live-read reps."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{Eval, Evidence, Finding, PlayerEvaluation}

  @impl true
  def name, do: :practice_structure

  @impl true
  def run(%Eval{
        player_eval: %PlayerEvaluation{growth_weekly_intent_hours: h, growth_live_read_pct: p}
      })
      when is_float(h) and is_float(p) and h >= 8.0 and p < 25.0 do
    [
      %Finding{
        detector: :practice_structure,
        kind: :gap,
        skill_tags: [],
        severity: 65,
        confidence: :high,
        headline: "High practice volume, very little of it against live reads",
        detail:
          "#{trim(h)} intentional hours a week, #{trim(p)}% of it spent making live decisions. The missing ingredient is not volume.",
        evidence: [
          Evidence.new(
            "player.evaluation.growth_weekly_intent_hours",
            "Intentional hours/week",
            trim(h)
          ),
          Evidence.new("player.evaluation.growth_live_read_pct", "Live-read share", "#{trim(p)}%")
        ]
      }
    ]
  end

  def run(%Eval{}), do: []

  # 16.0 -> "16", 2.4 -> "2.4" (Python's :g format).
  defp trim(f) do
    if f == Float.round(f), do: Integer.to_string(trunc(f)), else: Float.to_string(f)
  end
end

defmodule Hoopstack.Domain.Detectors.TrustedUntakenShot do
  @moduledoc "Flags when the coach trusts a shot the player skips when it's open."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding, PlayerEvaluation, SkillArea}
  alias Hoopstack.Domain.Ordinals.{Frequency, MakeRange}

  @impl true
  def name, do: :trusted_untaken_shot

  @impl true
  def run(%Eval{
        player_eval:
          %PlayerEvaluation{
            shot_skips_open_catch_shoot: %Frequency{} = skips,
            area_cs_make_range: %MakeRange{} = make
          } =
            pe,
        coach_eval: %CoachEvaluation{skill_cs_dependability: dep} = ce
      })
      when is_integer(dep) do
    skips_it = Frequency.at_least?(skips, :sometimes)
    unreliable = dep <= 7
    low_make = MakeRange.at_most?(make, :r40_60)

    if skips_it and unreliable and low_make do
      base = [
        Evidence.new(
          "coach.evaluation.skill_cs_dependability",
          "Catch-and-shoot dependability (coach)",
          dep
        ),
        Evidence.new(
          "player.evaluation.shot_skips_open_catch_shoot",
          "Skips open catch-and-shoot",
          titleize(skips.name)
        ),
        Evidence.new(
          "player.evaluation.area_cs_make_range",
          "Self-reported make rate",
          make_rate_label(make.name)
        )
      ]

      evidence =
        base
        |> maybe(
          ce.skill_top_reliable_action,
          "coach.evaluation.skill_top_reliable_action",
          "Coach's most reliable action"
        )
        |> maybe(
          pe.shot_best_percentage_shot,
          "player.evaluation.shot_best_percentage_shot",
          "Player's best-percentage shot"
        )

      [
        %Finding{
          detector: :trusted_untaken_shot,
          kind: :gap,
          skill_tags: [SkillArea.shooting()],
          severity: 78,
          confidence: :high,
          headline: "The shot the coach trusts is the one the player passes up",
          detail:
            "The coach leans on this shot; the player skips it when open and reports a modest make rate. " <>
              "The two accounts of how well he shoots it do not agree, and this engine will not decide which is true.",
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

  defp make_rate_label(:r0_20), do: "0-20%"
  defp make_rate_label(:r20_40), do: "20-40%"
  defp make_rate_label(:r40_60), do: "40-60%"
  defp make_rate_label(:r60_80), do: "60-80%"
  defp make_rate_label(:r80_100), do: "80-100%"
end
