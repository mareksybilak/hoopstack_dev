defmodule Hoopstack.Domain.Normalize do
  @moduledoc "Tier 3: coerce what we can, report everything we could not."

  alias Hoopstack.Domain.{CoachEvaluation, CoachPlan, Eval, Issue, PlayerEvaluation, PlayerPlan}
  alias Hoopstack.Domain.{Report, Scale, SkillArea, Values}

  alias Hoopstack.Domain.Ordinals.{
    FatigueDrop,
    Frequency,
    MakeRange,
    Position,
    ResetTime,
    SeasonContext,
    SizeVsPosition,
    VerticalUse,
    WorkoutCommitment
  }

  @semantic_nulls MapSet.new(["", "na", "n/a", "-", "none given", "n.a."])
  @number ~r/^-?\d+(\.\d+)?$/

  # Human labels for data-quality messages. The machine-readable dotted path stays on
  # %Issue{}.field_path; only the message a coach reads is humanized.
  @sources %{
    "player.evaluation" => "Player evaluation",
    "player.development_plan" => "Player development plan",
    "coach.evaluation" => "Coach evaluation",
    "coach.development_plan" => "Coach development plan"
  }

  @token_words %{
    "dm" => "decision-making",
    "cs" => "catch-and-shoot",
    "otd" => "off-the-dribble",
    "def" => "defensive",
    "phys" => "physical",
    "pct" => "percentage",
    "poss" => "possession",
    "mind" => "mindset"
  }

  @player_eval_spec [
    role_main_position: Position,
    role_coach_ask: :text,
    role_clarity_score: :scale,
    role_pressure_execution: Frequency,
    role_self_belief: :scale,
    dm_pauses_on_open_looks: Frequency,
    dm_prewires_drive_move: Frequency,
    dm_reads_rotations_early: Frequency,
    dm_recent_decision_example: :text,
    dm_self_belief: :scale,
    shot_best_percentage_shot: :text,
    shot_avoided_shot_reason: :text,
    shot_skips_open_catch_shoot: Frequency,
    shot_self_belief: :scale,
    mind_two_error_reaction: :text,
    mind_affects_shot_choice: Frequency,
    mind_reset_time: ResetTime,
    mind_self_belief: :scale,
    growth_weekly_intent_hours: :number,
    growth_live_read_pct: :percent,
    growth_top_limiter: :text,
    growth_self_belief: :scale,
    area_cs_self_belief: :scale,
    area_cs_make_range: MakeRange,
    area_cs_boost_conditions: :text,
    area_cs_drop_conditions: :text,
    area_otd_pullup_right: :scale,
    area_otd_pullup_left: :scale,
    area_otd_tough_defender: :text,
    area_finish_through_contact: :scale,
    area_finish_vs_length: :scale,
    area_finish_trust_avoid: :text,
    area_read_help_rotation: Frequency,
    area_read_late_clock_trust: :scale,
    area_read_fatigue_drop: FatigueDrop,
    area_def_stance_full_poss: :scale,
    area_def_closeout_command: :scale,
    area_def_exposed_when: :text,
    area_steady_game_to_game: :scale,
    area_steady_worst_game_cause: :text,
    phys_size_vs_position: SizeVsPosition,
    phys_first_step: :scale,
    phys_pace_change: :scale,
    phys_vertical_use: VerticalUse
  ]

  @player_plan_spec [
    plan_current_situation: SeasonContext,
    plan_other_sport: :yesno,
    plan_other_sport_name: :text,
    plan_workout_commitment: WorkoutCommitment,
    plan_breakthrough_1: :text,
    plan_breakthrough_2: :text,
    plan_breakthrough_3: :text,
    plan_selected_priorities: :skill_list
  ]

  @coach_eval_spec [
    role_grasp_score: :scale,
    role_consistent_execution: Frequency,
    role_pressure_drift: Frequency,
    role_observation_notes: :text,
    dm_spots_advantages: :scale,
    dm_shot_choice_quality: :scale,
    dm_handles_rotations: :scale,
    dm_prewired_choices: Frequency,
    dm_recent_game_note: :text,
    skill_cs_dependability: :scale,
    skill_finish_vs_length: :scale,
    skill_def_positioning: :scale,
    skill_def_motor: :scale,
    skill_top_reliable_action: :text,
    skill_least_reliable_action: :text,
    mind_emotion_control: :scale,
    mind_takes_coaching: :scale,
    mind_compete_level: :scale,
    mind_growth_note: :text,
    phys_size_vs_position: SizeVsPosition,
    phys_first_step: :scale,
    phys_pace_change: :scale,
    phys_vertical_use: VerticalUse
  ]

  @coach_plan_spec [
    plan_current_situation: SeasonContext,
    plan_priority_1: :skill,
    plan_priority_2: :skill,
    plan_priority_3: :skill,
    plan_priority_4: :skill,
    plan_priority_5: :skill,
    plan_outcome_1: :text,
    plan_outcome_2: :text,
    plan_outcome_3: :text
  ]

  @spec normalize(map) :: {Eval.t(), Report.t()}
  def normalize(raw) when is_map(raw) do
    player = submap(raw, "player")
    coach = submap(raw, "coach")

    {pe, i1} =
      section(
        submap(player, "evaluation"),
        @player_eval_spec,
        "player.evaluation",
        PlayerEvaluation,
        []
      )

    {pp, i2} =
      section(
        submap(player, "development_plan"),
        @player_plan_spec,
        "player.development_plan",
        PlayerPlan,
        i1
      )

    {ce, i3} =
      section(
        submap(coach, "evaluation"),
        @coach_eval_spec,
        "coach.evaluation",
        CoachEvaluation,
        i2
      )

    {cp, i4} =
      section(
        submap(coach, "development_plan"),
        @coach_plan_spec,
        "coach.development_plan",
        CoachPlan,
        i3
      )

    model = %Eval{player_eval: pe, player_plan: pp, coach_eval: ce, coach_plan: cp}
    {model, %Report{issues: Enum.reverse(i4)}}
  end

  defp submap(map, key) when is_map(map) do
    case Map.get(map, key) do
      m when is_map(m) -> m
      _ -> nil
    end
  end

  defp submap(_, _), do: nil

  # A missing section (not a map) leaves the submodel :unanswered.
  defp section(nil, _spec, _prefix, _struct_mod, issues), do: {:unanswered, issues}

  defp section(raw, spec, prefix, struct_mod, issues) when is_map(raw) do
    {fields, issues} =
      Enum.reduce(spec, {[], issues}, fn {name, kind}, {fields, issues} ->
        key = Atom.to_string(name)

        if Map.has_key?(raw, key) do
          path = prefix <> "." <> key
          {value, issues} = coerce(path, Map.fetch!(raw, key), kind, issues)
          {[{name, value} | fields], issues}
        else
          {fields, issues}
        end
      end)

    {struct(struct_mod, fields), issues}
  end

  # ---- coerce: returns {value, issues} ; a new issue is prepended ----

  defp coerce(path, raw, kind, issues) do
    if semantic_null?(raw) do
      {:unanswered, add(issues, path, raw, :unanswered, "#{label(path)} was left blank.")}
    else
      do_coerce(path, raw, kind, issues)
    end
  end

  defp do_coerce(path, raw, :scale, issues) do
    case Scale.parse(raw) do
      {:ok, n} ->
        {n, issues}

      :error ->
        {:unanswered,
         add(
           issues,
           path,
           raw,
           :dropped,
           ~s(#{label(path)}: "#{raw}" isn't a 1-10 rating, so it was ignored.)
         )}
    end
  end

  defp do_coerce(_path, raw, :text, issues), do: {String.trim(to_string(raw)), issues}

  defp do_coerce(path, raw, kind, issues) when kind in [:number, :percent] do
    text = String.trim(to_string(raw))

    stripped =
      if kind == :percent, do: text |> String.trim_trailing("%") |> String.trim(), else: text

    cond do
      not Regex.match?(@number, stripped) ->
        {:unanswered,
         add(
           issues,
           path,
           text,
           :dropped,
           ~s(#{label(path)}: "#{text}" isn't a number, so it was ignored.)
         )}

      stripped != text ->
        {String.to_float(ensure_float(stripped)),
         add(issues, path, text, :coerced, "#{label(path)} was read as #{stripped}.")}

      true ->
        {String.to_float(ensure_float(stripped)), issues}
    end
  end

  defp do_coerce(_path, raw, :yesno, issues),
    do: {String.starts_with?(Values.normalize_key(to_string(raw)), "y"), issues}

  defp do_coerce(_path, raw, :skill, issues), do: {SkillArea.from_label(to_string(raw)), issues}

  defp do_coerce(_path, raw, :skill_list, issues) when is_list(raw),
    do: {Enum.map(raw, &SkillArea.from_label(to_string(&1))), issues}

  defp do_coerce(path, raw, :skill_list, issues),
    do:
      {[],
       add(
         issues,
         path,
         to_string(raw),
         :dropped,
         "#{label(path)}: expected a list, so it was ignored."
       )}

  # A module kind is an ordinal/label — this clause is last, so marker atoms never reach it.
  defp do_coerce(path, raw, mod, issues) when is_atom(mod) do
    case mod.from_label(to_string(raw)) do
      {:ok, value} ->
        {value, issues}

      :error ->
        {:unanswered,
         add(
           issues,
           path,
           to_string(raw),
           :dropped,
           ~s(#{label(path)}: "#{raw}" isn't a recognised option, so it was ignored.)
         )}
    end
  end

  defp semantic_null?(raw) when is_binary(raw),
    do: MapSet.member?(@semantic_nulls, Values.normalize_key(raw))

  defp semantic_null?(nil), do: true
  defp semantic_null?(_), do: false

  # "15" -> "15.0" so String.to_float/1 accepts it; "15.5" is unchanged.
  defp ensure_float(s), do: if(String.contains?(s, "."), do: s, else: s <> ".0")

  # "coach.evaluation.dm_recent_game_note" -> "Coach evaluation · decision-making recent game note"
  defp label(path) do
    case String.split(path, ".") do
      [a, b, field] -> "#{source_label(a <> "." <> b)} · #{field_label(field)}"
      _ -> path
    end
  end

  defp source_label(source), do: Map.get(@sources, source, source)

  defp field_label(field) do
    field
    |> String.split("_")
    |> drop_leading_area()
    |> Enum.map_join(" ", &Map.get(@token_words, &1, &1))
  end

  # "area" is a bare grouping prefix (area_cs_make_range); it carries no meaning to a reader.
  defp drop_leading_area(["area", next | rest]), do: [next | rest]
  defp drop_leading_area(tokens), do: tokens

  defp add(issues, path, raw, action, message) do
    [
      %Issue{field_path: path, raw_value: to_string(raw), action: action, message: message}
      | issues
    ]
  end
end
