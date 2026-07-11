defmodule HoopstackWeb.CoachComponents do
  @moduledoc """
  Styled coach-summary components: the scale bar, finding card, Why toggle, data-quality
  banner, and the Reconcile block (season context, priority alignment, contradiction).
  """
  use HoopstackWeb, :html

  alias Hoopstack.Domain.Finding

  @doc "A 1–10 track with a filled (player) dot and an outlined (coach) dot, read from the finding's first two numeric evidence values."
  attr :finding, Finding, required: true

  def scale_bar(assigns) do
    [a, b] = two_values(assigns.finding.evidence)
    assigns = assign(assigns, a: a, b: b)

    ~H"""
    <div class="flex items-center gap-5 py-3.5 border-b border-hair">
      <div class="flex-none w-[170px] font-medium text-[15px]">{@finding.headline}</div>
      <div class="relative flex-1 h-8 min-w-[180px]">
        <div class="absolute top-1/2 left-0 right-0 h-px bg-hair2"></div>
        <div
          :if={@a}
          class="absolute top-1/2 w-[11px] h-[11px] rounded-full bg-ink -translate-x-1/2 -translate-y-1/2"
          style={"left:#{pos(@a)}%"}
        >
        </div>
        <div
          :if={@b}
          class="absolute top-1/2 w-[17px] h-[17px] rounded-full border-2 border-ink -translate-x-1/2 -translate-y-1/2"
          style={"left:#{pos(@b)}%"}
        >
        </div>
      </div>
      <div class="flex-none font-mono font-semibold text-[15px] tabular-nums">
        <span class="text-muted">P</span> {@a} <span class="text-muted">C</span> {@b}
      </div>
    </div>
    """
  end

  @doc "A finding headline + detail with a client-side Why toggle revealing its evidence."
  attr :finding, Finding, required: true

  def finding_card(assigns) do
    ~H"""
    <div class="border-b border-hair py-5">
      <h4 class="font-display font-semibold text-xl leading-snug max-w-[640px]">
        {@finding.headline}
      </h4>
      <p class="mt-2 text-sm leading-relaxed text-muted max-w-[640px]">{@finding.detail}</p>
      <.why :if={@finding.evidence != []} finding={@finding} />
    </div>
    """
  end

  @doc "A client-side (no round-trip) toggle showing a finding's evidence rows."
  attr :finding, Finding, required: true

  def why(assigns) do
    # A STABLE id derived from the finding — not System.unique_integer, which changes every
    # render and would reset the toggle's open/closed state on each re-render/navigation.
    assigns = assign(assigns, :panel_id, "why-#{:erlang.phash2(assigns.finding)}")

    ~H"""
    <button
      type="button"
      phx-click={JS.toggle(to: "##{@panel_id}")}
      class="mt-3.5 rounded-full font-mono font-semibold text-[11px] tracking-[0.1em] uppercase px-3.5 py-2 border border-hair2 text-ink cursor-pointer"
    >
      Why
    </button>
    <div id={@panel_id} class="hidden mt-3.5">
      <div :for={e <- @finding.evidence} class="flex justify-between gap-6 py-2 border-b border-hair">
        <span class="text-sm text-muted">{e.label}</span>
        <span class="font-mono font-semibold text-sm tabular-nums text-right text-ink">{e.value}</span>
      </div>
    </div>
    """
  end

  @doc "The dismissible data-quality banner listing ignored fields."
  attr :issues, :list, required: true

  def data_quality(assigns) do
    ~H"""
    <div
      id="data-quality"
      class="mt-5 flex items-center gap-3.5 bg-panel border border-hair2 rounded-[10px] px-3.5 py-3"
    >
      <span class="font-mono font-semibold text-[10px] tracking-[0.14em] uppercase text-muted whitespace-nowrap">
        Data quality
      </span>
      <span class="flex-1 text-[13px]">
        <span :for={i <- @issues} class="block">{i.message}</span>
      </span>
      <button
        type="button"
        phx-click={JS.hide(to: "#data-quality")}
        class="text-muted text-lg leading-none px-1.5 py-0.5 cursor-pointer"
      >
        ×
      </button>
    </div>
    """
  end

  @doc "Season context, priority alignment, and the (optional) contradiction — shown unresolved."
  attr :findings, :list, required: true
  attr :contradiction, Finding, default: nil

  def reconcile(assigns) do
    assigns =
      assign(assigns,
        season: Enum.find(assigns.findings, &(&1.detector == :season_context)),
        priorities: Enum.filter(assigns.findings, &(&1.detector == :priority_alignment))
      )

    ~H"""
    <p class="text-[13px] text-muted mt-1 mb-4">
      Shown unresolved. The two evaluations disagree here — neither is picked for you.
    </p>

    <div :if={@season}>
      <h4 class="font-display font-semibold text-lg leading-snug max-w-[640px]">
        {@season.headline}
      </h4>
      <div class="grid grid-cols-2 gap-4 mt-3">
        <div :for={e <- @season.evidence} class="bg-panel border border-hair rounded-xl p-4.5">
          <div class="font-mono font-semibold text-[11px] tracking-[0.14em] uppercase text-muted mb-2.5">
            {e.label}
          </div>
          <div class="font-medium text-base leading-relaxed">"{e.value}"</div>
        </div>
      </div>
      <div class="text-[13px] text-muted mt-3">{@season.detail}</div>
    </div>

    <div :if={@priorities != []} class="mt-6.5 border border-hair rounded-xl overflow-hidden">
      <div class="grid grid-cols-[1.6fr_1.3fr] bg-[#100E0C] border-b border-hair">
        <div class="px-4 py-2.5 font-mono font-semibold text-[11px] tracking-[0.1em] uppercase text-muted">
          Priority
        </div>
        <div class="px-4 py-2.5 font-mono font-semibold text-[11px] tracking-[0.1em] uppercase text-muted">
          Status
        </div>
      </div>
      <div :for={f <- @priorities}>
        <div
          :for={e <- f.evidence}
          class="grid grid-cols-[1.6fr_1.3fr] items-center border-b border-hair"
        >
          <div class="px-4 py-3 text-[15px]">{e.value}</div>
          <div class="px-4 py-3 font-mono font-semibold text-[10px] tracking-[0.12em] uppercase text-muted">
            {priority_tag(f.kind)}
          </div>
        </div>
      </div>
    </div>

    <div :if={@contradiction} class="mt-6.5 bg-panel border border-hair rounded-xl p-5">
      <div class="font-mono font-semibold text-[11px] tracking-[0.14em] uppercase text-muted mb-3.5">
        The contradiction — printed as given, resolved neither way
      </div>
      <div class="flex gap-7 flex-wrap">
        <div>
          <div class="text-xs text-muted mb-1.5">Player's best-percentage shot</div>
          <div class="font-mono font-semibold text-xl bg-raised border border-hair2 rounded-lg px-3.5 py-2 inline-block">
            {evidence_value(@contradiction.evidence, "shot_best_percentage_shot")}
          </div>
        </div>
        <div>
          <div class="text-xs text-muted mb-1.5">Self-reported catch-and-shoot make range</div>
          <div class="font-mono font-semibold text-xl tabular-nums bg-raised border border-hair2 rounded-lg px-3.5 py-2 inline-block">
            {evidence_value(@contradiction.evidence, "area_cs_make_range")}
          </div>
        </div>
      </div>
    </div>
    """
  end

  @doc "An inline SVG QR code of the given URL."
  attr :url, :string, required: true

  def qr(assigns) do
    svg =
      assigns.url
      |> EQRCode.encode()
      |> EQRCode.svg(width: 160, background_color: "#F4EEE3", color: "#14110E")

    assigns = assign(assigns, :svg, svg)

    ~H"""
    <div class="rounded-[10px] overflow-hidden">{Phoenix.HTML.raw(@svg)}</div>
    """
  end

  # --- geometry ---
  defp pos(v), do: (v - 1) / 9 * 100

  # The first two numeric evidence values (player, coach) or (right, left); nil when absent.
  defp two_values(evidence) do
    nums = evidence |> Enum.map(&parse_num(&1.value)) |> Enum.reject(&is_nil/1)

    case nums do
      [a, b | _] -> [a, b]
      [a] -> [a, nil]
      [] -> [nil, nil]
    end
  end

  defp parse_num(v) when is_binary(v) do
    case Integer.parse(v) do
      {n, _} -> n
      :error -> nil
    end
  end

  defp parse_num(v) when is_integer(v), do: v
  defp parse_num(_), do: nil

  defp priority_tag(:agreement), do: "Anchor"
  defp priority_tag(:gap), do: "Blind spot"
  defp priority_tag(:conflict), do: "Over-weighted"

  defp evidence_value(evidence, field_suffix) do
    case Enum.find(evidence, &String.ends_with?(&1.field_path, field_suffix)) do
      %{value: value} -> value
      nil -> nil
    end
  end
end
