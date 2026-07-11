defmodule HoopstackWeb.CoachLive do
  use HoopstackWeb, :live_view

  alias Hoopstack.Domain.Analyze
  alias Hoopstack.Domain.Drills.{Library, Select}
  alias Hoopstack.Evaluations

  import HoopstackWeb.CoachComponents

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(players: Evaluations.list_players())
     |> allow_upload(:eval,
       accept: ~w(.json application/json),
       auto_upload: true,
       max_entries: 1,
       max_file_size: 1_000_000,
       progress: &handle_progress/3
     )}
  end

  defp handle_progress(:eval, entry, socket) do
    if entry.done? do
      raw =
        consume_uploaded_entry(socket, entry, fn %{path: path} -> {:ok, File.read!(path)} end)

      case Evaluations.ingest(raw) do
        {:ok, player} ->
          {:noreply, push_navigate(socket, to: ~p"/players/#{player.id}")}

        {:reject, %{message: message}} ->
          {:noreply, put_flash(socket, :error, message)}

        {:error, :too_large} ->
          {:noreply,
           put_flash(socket, :error, "That file is too large — an evaluation is a few kilobytes.")}
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_event("noop", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_params(params, _uri, socket) do
    player = select_player(params, socket.assigns.players)

    cond do
      player ->
        %{analysis: analysis, quality: quality} = Evaluations.summary_for(player)

        # The adaptation-note link is shown only when THIS player's workout actually
        # contains the cue drill — for another player the engine may pick other drills
        # and the note would be off-topic.
        workout = Select.select(analysis)
        has_cue_drill = Enum.any?(workout.drills, &(&1.drill.id == Library.cue_drill_id()))

        {:noreply,
         assign(socket,
           player: player,
           analysis: analysis,
           quality: quality,
           share_url: Evaluations.share_url(player),
           has_cue_drill: has_cue_drill
         )}

      params["id"] ->
        # An id was given but no such player — go back to the app root.
        {:noreply, push_navigate(socket, to: ~p"/")}

      true ->
        # No players at all: the empty state.
        {:noreply,
         assign(socket,
           player: nil,
           analysis: nil,
           quality: nil,
           share_url: nil,
           has_cue_drill: false
         )}
    end
  end

  # /players/:id — the named player, if the id is a valid UUID that exists.
  # Cast first: Repo.get on a non-UUID binary_id RAISES Ecto.Query.CastError, not nil,
  # so `/players/garbage` would 500 without this guard (spec §7 wants a redirect).
  defp select_player(%{"id" => id}, _players) do
    case Ecto.UUID.cast(id) do
      {:ok, uuid} -> Evaluations.get_player(uuid)
      :error -> nil
    end
  end

  # / — the newest player, or nil.
  defp select_player(_params, [player | _]), do: player
  defp select_player(_params, []), do: nil

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-page text-ink font-body">
      <.rail players={@players} current={@player} uploads={@uploads} />
      <div class="ml-[248px]">
        <%= if @player do %>
          <.summary
            player={@player}
            analysis={@analysis}
            quality={@quality}
            share_url={@share_url}
            has_cue_drill={@has_cue_drill}
          />
        <% else %>
          <.empty_state />
        <% end %>
      </div>
      <.upload_toast :if={@flash["error"]} message={@flash["error"]} />
    </div>
    """
  end

  # rail/1 is a self-contained fixed aside — all tags balanced inside the one ~H block,
  # since HEEx will not compile a tag opened in one component and closed in another.
  defp rail(assigns) do
    ~H"""
    <aside class="fixed left-0 top-0 bottom-0 w-[248px] border-r border-hair bg-[#100E0C] flex flex-col">
      <div class="px-5 pt-5 pb-4 flex items-center gap-2.5 border-b border-hair">
        <div class="w-[17px] h-[17px] rounded-full border-[3px] border-brand"></div>
        <span class="font-display font-extrabold text-lg tracking-tight">hoopstack</span>
      </div>
      <nav class="p-3.5 flex flex-col gap-1.5 flex-1">
        <div class="font-mono text-[10px] tracking-[0.16em] uppercase text-muted px-2 pb-2 pt-0.5">
          Players
        </div>
        <.link
          :for={p <- @players}
          patch={~p"/players/#{p.id}"}
          class={[
            "text-left rounded-[10px] px-3.5 py-3",
            if(@current && p.id == @current.id,
              do: "bg-raised border border-hair2",
              else: "hover:bg-panel"
            )
          ]}
        >
          <div class="font-bold text-[15px]">{p.position || "—"}</div>
          <div class="font-mono text-xs text-muted mt-0.5">
            {Calendar.strftime(p.uploaded_at, "%d %b, %H:%M")}
          </div>
        </.link>
      </nav>
      <form id="dropzone-form" phx-change="noop" phx-submit="noop" class="m-3.5">
        <label
          class="relative block border border-dashed border-hair2 rounded-[10px] p-3.5 text-center cursor-pointer hover:border-muted"
          phx-drop-target={@uploads.eval.ref}
        >
          <.live_file_input upload={@uploads.eval} class="sr-only" />
          <div class="font-semibold text-[13px]">Drop an evaluation</div>
          <div class="font-mono text-[11px] text-muted mt-1">or click to choose a file</div>
          <div class="hidden [.phx-drop-target-active_&]:flex fixed inset-0 z-20 items-center justify-center bg-black/80 backdrop-blur-sm">
            <div class="border-2 border-dashed border-hair2 rounded-[18px] px-20 py-14 text-center bg-page">
              <div class="font-display font-bold text-2xl">Drop evaluation to load</div>
              <div class="font-mono text-[13px] text-muted mt-2">
                .json from a hoopstack evaluation
              </div>
            </div>
          </div>
        </label>
        <div
          :for={{_ref, msg} <- upload_error_messages(@uploads.eval)}
          class="mt-2 font-mono text-[11px] text-brand"
        >
          {msg}
        </div>
      </form>
      <a
        href={~p"/about"}
        class="mx-3.5 mb-3.5 mt-1 block text-center font-mono text-[11px] tracking-[0.12em] uppercase text-muted hover:text-ink border-t border-hair pt-3.5"
      >
        O aplikacji
      </a>
    </aside>
    """
  end

  # Surface client-side upload rejections (e.g. a file over the size cap) so a bad drop
  # is not a silent no-op — those never reach `handle_progress`/`ingest`.
  defp upload_error_messages(upload) do
    entry_errors =
      for entry <- upload.entries, err <- upload_errors(upload, entry), do: {entry.ref, msg(err)}

    config_errors = for err <- upload_errors(upload), do: {"config", msg(err)}
    entry_errors ++ config_errors
  end

  defp msg(:too_large), do: "That file is too large — an evaluation is a few kilobytes."
  defp msg(:not_accepted), do: "Only a .json evaluation file is accepted."
  defp msg(:too_many_files), do: "Drop one evaluation at a time."
  defp msg(_), do: "That file couldn't be read."

  # The "Upload failed" toast — reads the reject/too-large message the progress handler flashed.
  attr :message, :string, required: true

  defp upload_toast(assigns) do
    ~H"""
    <div class="fixed bottom-6 right-6 max-w-[520px] bg-raised border border-hair2 border-l-[3px] rounded-[10px] px-4 py-3.5 flex gap-3 items-start z-30">
      <span class="font-mono font-semibold text-[10px] tracking-[0.14em] uppercase text-muted whitespace-nowrap mt-0.5">
        Upload failed
      </span>
      <span class="flex-1 text-[13px] leading-relaxed">{@message}</span>
    </div>
    """
  end

  defp empty_state(assigns) do
    ~H"""
    <div class="flex items-center justify-center min-h-screen text-center">
      <div>
        <h2 class="font-display font-bold text-2xl">No evaluations yet.</h2>
        <p class="text-muted mt-3">Drop a hoopstack evaluation JSON to see the player summary.</p>
      </div>
    </div>
    """
  end

  # Every finding now has a home: :strength/cross_perspective :agreement → strengths;
  # :gap/:asymmetry (except priority_alignment) → work_on_first; season_context,
  # priority_alignment (any variant), and all :conflict → reconcile; coach_identity →
  # the header; trusted_untaken_shot additionally feeds the contradiction card.
  # start_here renders in its own card.
  defp partition(%{findings: findings} = analysis) do
    start_here = Analyze.start_here(analysis)

    %{
      start_here: start_here,
      # gaps/asymmetries as cards — but NOT priority_alignment (its blind-spot gap belongs
      # in the Reconcile table, not a second time here), and not start_here itself.
      work_on_first:
        Enum.filter(findings, fn f ->
          f.kind in [:gap, :asymmetry] and f.detector != :priority_alignment and f != start_here
        end),
      strengths:
        Enum.filter(findings, fn f ->
          f.kind == :strength or (f.detector == :cross_perspective and f.kind == :agreement)
        end),
      # season cards, the priority-alignment table (all its variants), and every :conflict
      # (cross_perspective disagreements + the priority over-weighted conflict) — so no
      # conflict finding is silently dropped.
      reconcile:
        Enum.filter(findings, fn f ->
          f.detector in [:season_context, :priority_alignment] or f.kind == :conflict
        end),
      # trusted_untaken_shot also appears as a Work-on-first card; here its evidence renders
      # the "contradiction" card. Same finding, two presentations (spec §5).
      contradiction: Enum.find(findings, fn f -> f.detector == :trusted_untaken_shot end),
      header_note: Enum.find(findings, fn f -> f.detector == :coach_identity end)
    }
  end

  defp summary(assigns) do
    assigns = assign(assigns, :sections, partition(assigns.analysis))

    ~H"""
    <div class="flex-1 min-w-0 px-11 pb-24">
      <.data_quality :if={@quality.issues != []} issues={@quality.issues} />

      <header class="pt-8 pb-7 border-b border-hair">
        <div class="flex items-center gap-3.5">
          <span class="font-display font-extrabold text-6xl tracking-tight leading-[0.9]">
            {@player.position || "—"}
          </span>
          <span class="font-mono text-xs text-muted border border-hair2 rounded-full px-3 py-1.5">
            uploaded {Calendar.strftime(@player.uploaded_at, "%d %b, %H:%M")}
          </span>
        </div>
        <blockquote
          :if={@sections.header_note}
          class="mt-5 pl-5 border-l-2 border-hair2 font-display font-medium text-xl leading-relaxed max-w-[720px]"
        >
          "{@sections.header_note.detail}"
          <span class="block mt-3 font-mono text-xs text-muted uppercase">— Coach evaluation</span>
        </blockquote>
      </header>

      <section
        :if={@sections.start_here}
        class="mt-7 bg-brand-soft border border-brand/35 rounded-2xl px-7 py-7 text-ink"
      >
        <div class="font-mono font-bold text-[11px] tracking-[0.2em] uppercase text-brand mb-3">
          Start here
        </div>
        <h2 class="font-display font-extrabold text-[34px] leading-[1.05] tracking-tight">
          {@sections.start_here.headline}
        </h2>
        <p class="mt-3.5 font-medium text-base leading-relaxed max-w-[640px] text-muted">
          {@sections.start_here.detail}
        </p>
        <.why finding={@sections.start_here} />
      </section>

      <section :if={@sections.strengths != []} class="mt-9">
        <h3 class="font-mono font-bold text-[13px] tracking-[0.18em] uppercase text-muted">
          Confirmed strengths
        </h3>
        <.scale_bar :for={f <- @sections.strengths} finding={f} />
      </section>

      <section :if={@sections.work_on_first != []} class="mt-9">
        <h3 class="font-mono font-bold text-[13px] tracking-[0.18em] uppercase text-muted mb-1">
          Work on first
        </h3>
        <.finding_card :for={f <- @sections.work_on_first} finding={f} />
      </section>

      <section :if={@sections.reconcile != [] or @sections.contradiction} class="mt-9">
        <h3 class="font-mono font-bold text-[13px] tracking-[0.18em] uppercase text-muted">
          Reconcile
        </h3>
        <.reconcile findings={@sections.reconcile} contradiction={@sections.contradiction} />
      </section>

      <.share share_url={@share_url} has_cue_drill={@has_cue_drill} />
    </div>
    """
  end

  defp share(assigns) do
    ~H"""
    <section class="mt-9 bg-panel border border-hair rounded-2xl px-7 py-6 flex gap-7 items-center flex-wrap">
      <div class="flex-1 min-w-[240px]">
        <h3 class="font-mono font-bold text-[13px] tracking-[0.18em] uppercase text-muted">
          Hand off to the player
        </h3>
        <p class="mt-2 mb-4 text-sm leading-relaxed max-w-[420px]">
          Give the player this link or the code. They open it straight on the workout — no login.
        </p>
        <div class="flex items-center gap-2.5 flex-wrap">
          <code class="font-mono text-[13px] text-muted bg-raised border border-hair2 rounded-lg px-3 py-2.5">{@share_url}</code>
          <a
            href={@share_url}
            class="bg-brand rounded-lg text-[#1A0C05] font-bold text-[13px] px-4.5 py-2.5"
          >
            Open workout
          </a>
        </div>
        <div :if={@has_cue_drill} class="mt-4 flex items-center gap-3.5 flex-wrap">
          <p class="text-[13px] text-muted">
            This workout includes the adaptation drill — <span class="text-ink font-semibold">Live Cue
            Series</span>.
          </p>
          <a
            href={~p"/about/adaptation"}
            class="inline-block border-2 border-brand rounded-lg text-brand font-bold text-[13px] px-4.5 py-2.5 hover:bg-brand hover:text-[#1A0C05]"
          >
            Why this drill? Read the note
          </a>
        </div>
      </div>
      <.qr url={@share_url} />
    </section>
    """
  end
end
