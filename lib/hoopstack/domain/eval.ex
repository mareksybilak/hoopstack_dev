defmodule Hoopstack.Domain.PlayerEvaluation do
  @moduledoc "Fields mirror the raw JSON keys, so evidence field paths are trivially derivable."

  @type t :: %__MODULE__{}

  # credo:disable-for-next-line Credo.Check.Warning.StructFieldAmount
  defstruct role_main_position: :unanswered,
            role_coach_ask: :unanswered,
            role_clarity_score: :unanswered,
            role_pressure_execution: :unanswered,
            role_self_belief: :unanswered,
            dm_pauses_on_open_looks: :unanswered,
            dm_prewires_drive_move: :unanswered,
            dm_reads_rotations_early: :unanswered,
            dm_recent_decision_example: :unanswered,
            dm_self_belief: :unanswered,
            shot_best_percentage_shot: :unanswered,
            shot_avoided_shot_reason: :unanswered,
            shot_skips_open_catch_shoot: :unanswered,
            shot_self_belief: :unanswered,
            mind_two_error_reaction: :unanswered,
            mind_affects_shot_choice: :unanswered,
            mind_reset_time: :unanswered,
            mind_self_belief: :unanswered,
            growth_weekly_intent_hours: :unanswered,
            growth_live_read_pct: :unanswered,
            growth_top_limiter: :unanswered,
            growth_self_belief: :unanswered,
            area_cs_self_belief: :unanswered,
            area_cs_make_range: :unanswered,
            area_cs_boost_conditions: :unanswered,
            area_cs_drop_conditions: :unanswered,
            area_otd_pullup_right: :unanswered,
            area_otd_pullup_left: :unanswered,
            area_otd_tough_defender: :unanswered,
            area_finish_through_contact: :unanswered,
            area_finish_vs_length: :unanswered,
            area_finish_trust_avoid: :unanswered,
            area_read_help_rotation: :unanswered,
            area_read_late_clock_trust: :unanswered,
            area_read_fatigue_drop: :unanswered,
            area_def_stance_full_poss: :unanswered,
            area_def_closeout_command: :unanswered,
            area_def_exposed_when: :unanswered,
            area_steady_game_to_game: :unanswered,
            area_steady_worst_game_cause: :unanswered,
            phys_size_vs_position: :unanswered,
            phys_first_step: :unanswered,
            phys_pace_change: :unanswered,
            phys_vertical_use: :unanswered
end

defmodule Hoopstack.Domain.PlayerPlan do
  @moduledoc "Player-authored plan block."

  @type t :: %__MODULE__{}

  defstruct plan_current_situation: :unanswered,
            plan_other_sport: :unanswered,
            plan_other_sport_name: :unanswered,
            plan_workout_commitment: :unanswered,
            plan_breakthrough_1: :unanswered,
            plan_breakthrough_2: :unanswered,
            plan_breakthrough_3: :unanswered,
            # NOT :unanswered — an empty selection is meaningful (the player chose nothing).
            plan_selected_priorities: []
end

defmodule Hoopstack.Domain.CoachEvaluation do
  @moduledoc "Coach-authored evaluation block."

  @type t :: %__MODULE__{}

  defstruct role_grasp_score: :unanswered,
            role_consistent_execution: :unanswered,
            role_pressure_drift: :unanswered,
            role_observation_notes: :unanswered,
            dm_spots_advantages: :unanswered,
            dm_shot_choice_quality: :unanswered,
            dm_handles_rotations: :unanswered,
            dm_prewired_choices: :unanswered,
            dm_recent_game_note: :unanswered,
            skill_cs_dependability: :unanswered,
            skill_finish_vs_length: :unanswered,
            skill_def_positioning: :unanswered,
            skill_def_motor: :unanswered,
            skill_top_reliable_action: :unanswered,
            skill_least_reliable_action: :unanswered,
            mind_emotion_control: :unanswered,
            mind_takes_coaching: :unanswered,
            mind_compete_level: :unanswered,
            mind_growth_note: :unanswered,
            phys_size_vs_position: :unanswered,
            phys_first_step: :unanswered,
            phys_pace_change: :unanswered,
            phys_vertical_use: :unanswered
end

defmodule Hoopstack.Domain.CoachPlan do
  @moduledoc "Coach-authored plan block."

  @type t :: %__MODULE__{}

  defstruct plan_current_situation: :unanswered,
            plan_priority_1: :unanswered,
            plan_priority_2: :unanswered,
            plan_priority_3: :unanswered,
            plan_priority_4: :unanswered,
            plan_priority_5: :unanswered,
            plan_outcome_1: :unanswered,
            plan_outcome_2: :unanswered,
            plan_outcome_3: :unanswered

  alias Hoopstack.Domain.SkillArea

  @spec ranked_priorities(%__MODULE__{}) :: [{1..5, SkillArea.t()}]
  def ranked_priorities(%__MODULE__{} = plan) do
    [
      {1, plan.plan_priority_1},
      {2, plan.plan_priority_2},
      {3, plan.plan_priority_3},
      {4, plan.plan_priority_4},
      {5, plan.plan_priority_5}
    ]
    |> Enum.filter(fn {_rank, area} -> match?(%SkillArea{}, area) end)
  end
end

defmodule Hoopstack.Domain.Eval do
  @moduledoc "The top-level evaluation envelope: four independently-optional sub-blocks."

  alias Hoopstack.Domain.{CoachEvaluation, CoachPlan, PlayerEvaluation, PlayerPlan}

  defstruct schema_version: 1,
            player_eval: :unanswered,
            player_plan: :unanswered,
            coach_eval: :unanswered,
            coach_plan: :unanswered

  @type t :: %__MODULE__{
          schema_version: integer,
          player_eval: PlayerEvaluation.t() | :unanswered,
          player_plan: PlayerPlan.t() | :unanswered,
          coach_eval: CoachEvaluation.t() | :unanswered,
          coach_plan: CoachPlan.t() | :unanswered
        }
end
