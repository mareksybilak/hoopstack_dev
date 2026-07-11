defmodule Hoopstack.Domain.Drills.Library do
  @moduledoc """
  The fixed catalog of 16 drills: a warmup, a cooldown, and 14 skill/read/
  conditioning drills tagged with skill areas and the detector findings they
  address.
  """

  alias Hoopstack.Domain.Drills.Drill
  alias Hoopstack.Domain.SkillArea

  def warmup_id, do: :warmup_dynamic
  def cooldown_id, do: :cooldown_mobility
  def cue_drill_id, do: :live_cue_series

  # Convenience so the table below reads cleanly.
  defp shooting, do: SkillArea.shooting()
  defp ball_control, do: SkillArea.ball_control()
  defp defense, do: SkillArea.defense_on_ball()
  defp finishing, do: SkillArea.finishing()
  defp awareness, do: SkillArea.awareness_dm()

  @spec all() :: [Drill.t()]
  def all do
    [
      %Drill{
        id: :warmup_dynamic,
        name: "Dynamic warm-up",
        kind: :warmup,
        players_needed: 1,
        duration_min: 8,
        skill_tags: [],
        addresses: [],
        description:
          "Two laps of the court, then leg swings, lunges with a twist, and 20 form shots from the restricted area. Get the feet warm before anything is timed."
      },
      %Drill{
        id: :live_cue_series,
        name: "Live Cue Series",
        kind: :read,
        players_needed: 1,
        duration_min: 12,
        skill_tags: [awareness(), shooting()],
        addresses: [:prewiring, :practice_structure],
        description:
          "Start in triple-threat at the arc. The app calls a random cue after a random delay: shoot, right, or left. Execute only what you hear. Do not pre-decide. Rounds five and six run straight off a conditioning burst."
      },
      %Drill{
        id: :delayed_catch_shoot,
        name: "Delayed catch-and-shoot",
        kind: :read,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [shooting()],
        addresses: [:trusted_untaken_shot],
        description:
          "Spot up and hold. A self-pass off the backboard arrives on a random count between two and eight seconds. Shoot in rhythm off a cold start."
      },
      %Drill{
        id: :weak_hand_pullup_ladder,
        name: "Weak-hand pull-up ladder",
        kind: :skill,
        players_needed: 1,
        duration_min: 12,
        skill_tags: [shooting(), ball_control()],
        addresses: [:asymmetry],
        description:
          "Five pull-ups going right from each of five spots. Reset to the arc between spots. Track makes out loud; the number is the point."
      },
      %Drill{
        id: :catch_shoot_volume,
        name: "Catch-and-shoot volume",
        kind: :skill,
        players_needed: 1,
        duration_min: 12,
        skill_tags: [shooting()],
        addresses: [:trusted_untaken_shot],
        description: "Seven spots, ten shots each, off a self-pass. Chart every make."
      },
      %Drill{
        id: :finish_over_length,
        name: "Finishing over length",
        kind: :skill,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [finishing()],
        addresses: [:asymmetry],
        description:
          "Drive from the wing and finish over a raised pad or chair placed at the rim. High off-hand release, no drifting under the backboard."
      },
      %Drill{
        id: :contact_finish_series,
        name: "Contact finish series",
        kind: :skill,
        players_needed: 2,
        duration_min: 10,
        skill_tags: [finishing()],
        addresses: [],
        description: "Drive into a pad, absorb, finish. Both sides, both hands."
      },
      %Drill{
        id: :closeout_footwork,
        name: "Closeout footwork",
        kind: :skill,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [defense()],
        addresses: [],
        description:
          "Sprint from the paint to a cone at the arc, chop the feet, contest high, then slide back. Ten reps each side."
      },
      %Drill{
        id: :stance_hold_possession,
        name: "Full-possession stance hold",
        kind: :skill,
        players_needed: 1,
        duration_min: 8,
        skill_tags: [defense()],
        addresses: [],
        description: "Slide the width of the lane for 24 seconds without standing up. Six reps."
      },
      %Drill{
        id: :live_closeout_read,
        name: "Live closeout read",
        kind: :read,
        players_needed: 2,
        duration_min: 12,
        skill_tags: [awareness(), defense()],
        addresses: [:prewiring],
        description:
          "A partner closes out hard, short, or late at random. Shoot, drive, or attack the closeout depending on what you see."
      },
      %Drill{
        id: :two_ball_handling,
        name: "Two-ball handling",
        kind: :skill,
        players_needed: 1,
        duration_min: 8,
        skill_tags: [ball_control()],
        addresses: [],
        description: "Simultaneous, alternating, then crossover series. Eyes up throughout."
      },
      %Drill{
        id: :pace_change_attack,
        name: "Change-of-pace attack",
        kind: :skill,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [ball_control(), finishing()],
        addresses: [],
        description:
          "Walk the ball into the lane, explode past a cone, decelerate, finish. The gear change is the rep, not the speed."
      },
      # Addresses prewiring ONLY. live_cue_series addresses prewiring AND practice_structure, so it
      # outscores this drill for the seeded READ slot rather than losing the id tiebreak to it.
      %Drill{
        id: :late_clock_decisions,
        name: "Late-clock decisions",
        kind: :read,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [awareness(), shooting()],
        addresses: [:prewiring],
        description:
          "Set a six-second shot clock. Catch, read the cone alignment, and generate a shot before the buzzer. Reset immediately."
      },
      %Drill{
        id: :fatigue_shooting_burst,
        name: "Fatigue shooting burst",
        kind: :conditioning,
        players_needed: 1,
        duration_min: 10,
        skill_tags: [shooting()],
        addresses: [:practice_structure],
        description:
          "Suicide sprint, then five catch-and-shoot threes before the breath returns. Four rounds."
      },
      %Drill{
        id: :scramble_rotations,
        name: "Scramble rotations",
        kind: :skill,
        players_needed: 3,
        duration_min: 12,
        skill_tags: [defense(), awareness()],
        addresses: [],
        description: "Three-player shell. Rotate on the pass, recover on the drive."
      },
      %Drill{
        id: :cooldown_mobility,
        name: "Cool-down and mobility",
        kind: :cooldown,
        players_needed: 1,
        duration_min: 5,
        skill_tags: [],
        addresses: [],
        description: "Hip openers, calf and hamstring work, three minutes of easy breathing."
      }
    ]
  end

  @spec by_id(atom) :: Drill.t()
  def by_id(id), do: Enum.find(all(), &(&1.id == id)) || raise(KeyError, "no drill #{id}")
end
