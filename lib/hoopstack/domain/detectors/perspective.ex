defmodule Hoopstack.Domain.Detectors.CrossPerspective do
  @moduledoc "Compares matched player/coach scale fields and flags conflict or agreement."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachEvaluation, Eval, Evidence, Finding, PlayerEvaluation}

  # {label, player field, coach field}
  @pairs [
    {"Role understanding", :role_clarity_score, :role_grasp_score},
    {"Emotional control", :mind_self_belief, :mind_emotion_control},
    {"First step", :phys_first_step, :phys_first_step},
    {"Change of pace", :phys_pace_change, :phys_pace_change},
    {"Finishing vs length", :area_finish_vs_length, :skill_finish_vs_length}
  ]

  @impl true
  def name, do: :cross_perspective

  @impl true
  def run(%Eval{player_eval: %PlayerEvaluation{} = pe, coach_eval: %CoachEvaluation{} = ce}) do
    Enum.flat_map(@pairs, fn {label, pf, cf} ->
      with p when is_integer(p) <- Map.fetch!(pe, pf),
           c when is_integer(c) <- Map.fetch!(ce, cf) do
        finding_for(label, pf, cf, p, c)
      else
        _ -> []
      end
    end)
  end

  def run(%Eval{}), do: []

  defp finding_for(label, pf, cf, p, c) do
    delta = abs(p - c)

    evidence = [
      Evidence.new("player.evaluation.#{pf}", "#{label} (player)", p),
      Evidence.new("coach.evaluation.#{cf}", "#{label} (coach)", c)
    ]

    cond do
      delta >= 3 ->
        [
          %Finding{
            detector: :cross_perspective,
            kind: :conflict,
            skill_tags: [],
            severity: 40 + 5 * delta,
            confidence: :high,
            headline: "#{label}: coach and player disagree",
            detail: "The player rates #{String.downcase(label)} #{p}; the coach rates it #{c}.",
            evidence: evidence
          }
        ]

      delta <= 1 ->
        [
          %Finding{
            detector: :cross_perspective,
            kind: :agreement,
            skill_tags: [],
            severity: 10,
            confidence: :high,
            headline: "#{label}: both perspectives agree",
            detail: "Player #{p}, coach #{c}.",
            evidence: evidence
          }
        ]

      true ->
        []
    end
  end
end

defmodule Hoopstack.Domain.Detectors.SeasonContext do
  @moduledoc "Flags when the player's and coach's forms describe different points in the season."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachPlan, Eval, Evidence, Finding, PlayerPlan}
  alias Hoopstack.Domain.Ordinals.SeasonContext, as: Season

  @impl true
  def name, do: :season_context

  @impl true
  def run(%Eval{
        player_plan: %PlayerPlan{plan_current_situation: %Season{} = ps},
        coach_plan: %CoachPlan{plan_current_situation: %Season{} = cs}
      })
      when ps != cs do
    [
      %Finding{
        detector: :season_context,
        kind: :context,
        skill_tags: [],
        severity: 70,
        confidence: :high,
        headline: "Coach and player describe different points in the season",
        detail:
          "This changes the whole training prescription. Reconcile it before " <>
            "committing to a plan; the engine will not choose for you.",
        evidence: [
          Evidence.new(
            "player.development_plan.plan_current_situation",
            "Season (player)",
            titleize(ps.name)
          ),
          Evidence.new(
            "coach.development_plan.plan_current_situation",
            "Season (coach)",
            titleize(cs.name)
          )
        ]
      }
    ]
  end

  def run(%Eval{}), do: []

  defp titleize(name) do
    name
    |> Atom.to_string()
    |> String.replace("_", " ")
    |> String.split()
    |> Enum.map_join(" ", &String.capitalize/1)
  end
end

defmodule Hoopstack.Domain.Detectors.PriorityAlignment do
  @moduledoc "Compares the player's selected priorities against the coach's ranked priorities."
  @behaviour Hoopstack.Domain.Detector

  alias Hoopstack.Domain.{CoachPlan, Eval, Evidence, Finding, PlayerPlan, SkillArea}

  @impl true
  def name, do: :priority_alignment

  @impl true
  def run(%Eval{player_plan: %PlayerPlan{} = pp, coach_plan: %CoachPlan{} = cp}) do
    player_picks = pp.plan_selected_priorities
    coach_ranked = CoachPlan.ranked_priorities(cp)

    if player_picks == [] or player_picks == :unanswered or coach_ranked == [] do
      []
    else
      known_picks = Enum.filter(player_picks, & &1.known?)

      known_ranked =
        for {rank, %SkillArea{known?: true} = area} <- coach_ranked, do: {area, rank}

      coach_map = Map.new(known_ranked)

      build_findings(known_picks, known_ranked, coach_map)
    end
  end

  def run(%Eval{}), do: []

  defp build_findings(player_picks, coach_ranked, coach_map) do
    player_set = MapSet.new(player_picks)

    anchors =
      player_picks
      |> Enum.filter(&Map.has_key?(coach_map, &1))
      |> Enum.uniq()
      |> Enum.sort_by(&coach_map[&1])

    blind =
      coach_ranked
      |> Enum.filter(fn {area, rank} -> rank <= 3 and not MapSet.member?(player_set, area) end)
      |> Enum.map(&elem(&1, 0))
      |> Enum.sort_by(&coach_map[&1])

    over =
      player_picks
      |> Enum.filter(fn area -> Map.get(coach_map, area, 99) >= 5 end)
      |> Enum.sort_by(& &1.key)

    List.flatten([
      anchor_finding(anchors, coach_map),
      blind_finding(blind, coach_map),
      over_finding(over, coach_map)
    ])
  end

  defp anchor_finding([], _), do: []

  defp anchor_finding([first | _] = anchors, coach_map) do
    [
      %Finding{
        detector: :priority_alignment,
        kind: :agreement,
        skill_tags: anchors,
        severity: 10,
        confidence: :high,
        headline: "Shared priority: #{first.label}",
        detail: "Both the coach and the player put this near the top. Anchor the plan here.",
        evidence:
          Enum.map(
            anchors,
            &Evidence.new(
              "coach.development_plan.plan_priority_#{coach_map[&1]}",
              "Coach priority",
              &1.label
            )
          )
      }
    ]
  end

  defp blind_finding([], _), do: []

  defp blind_finding(blind, coach_map) do
    [
      %Finding{
        detector: :priority_alignment,
        kind: :gap,
        skill_tags: blind,
        severity: 60,
        confidence: :high,
        headline: "The player is not asking to work on what the coach ranks highest",
        detail:
          "These sit in the coach's top three and appear nowhere in the player's chosen priorities.",
        evidence:
          Enum.map(
            blind,
            &Evidence.new(
              "coach.development_plan.plan_priority_#{coach_map[&1]}",
              "Coach priority ##{coach_map[&1]}",
              &1.label
            )
          )
      }
    ]
  end

  defp over_finding([], _), do: []

  defp over_finding(over, coach_map) do
    [
      %Finding{
        detector: :priority_alignment,
        kind: :conflict,
        skill_tags: over,
        severity: 40,
        confidence: :medium,
        headline: "The player is prioritising what the coach ranks last",
        detail: "Worth a conversation before it eats training time.",
        evidence:
          Enum.map(
            over,
            &Evidence.new(
              "coach.development_plan.plan_priority_#{coach_map[&1]}",
              "Coach priority ##{coach_map[&1]}",
              &1.label
            )
          )
      }
    ]
  end
end
