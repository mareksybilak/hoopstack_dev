// Hoopstack player workout demo — a stand-in for the future Flutter app (spec D15).
// Framework-free: fetches GET /api/workout/:token and drives the phone-frame flow.
// It knows nothing about the domain; the fetched JSON is the whole contract.

const root = document.getElementById("w-flow");
const token = root.dataset.shareToken;
const storeKey = `hoopstack:w:${token}`;

let workout = null; // {focus, total_min, drills:[...]}
let index = 0; // current drill index

// --- localStorage progress (P9) ---
function loadIndex() {
  const raw = localStorage.getItem(storeKey);
  if (raw == null) return null;
  try {
    const v = JSON.parse(raw);
    if (v && Number.isInteger(v.drillIndex) && v.drillIndex >= 0) return v.drillIndex;
  } catch (_) {}
  clearProgress(); // spec §7: a corrupt/out-of-shape value is cleared, not just ignored
  return null;
}
function saveIndex(i) {
  try { localStorage.setItem(storeKey, JSON.stringify({ drillIndex: i })); } catch (_) {}
}
function clearProgress() {
  try { localStorage.removeItem(storeKey); } catch (_) {}
}

// --- boot: fetch the real endpoint (P1) ---
async function boot() {
  renderLoading();
  let res;
  try {
    res = await fetch(`/api/workout/${encodeURIComponent(token)}`, {
      headers: { accept: "application/json" },
    });
  } catch (_) {
    return renderError();
  }
  if (res.status === 404) return renderInvalid();
  if (!res.ok) return renderError();
  try {
    workout = await res.json();
  } catch (_) {
    return renderError();
  }
  renderOpen();
}

// --- helpers ---
function fmt(min) {
  const m = Math.max(0, Math.floor(min || 0));
  return `${m}:00`;
}
function el(html) { root.innerHTML = html; }
function $(sel) { return root.querySelector(sel); }
function escapeHtml(s) {
  return String(s == null ? "" : s).replace(/[&<>"']/g, (c) =>
    ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c])
  );
}

// --- screens: loading / errors (P7 error states, §7) ---
function renderLoading() {
  el(`<div class="w-center"><div class="w-spinner"></div></div>`);
}
function renderInvalid() {
  el(`<div class="w-center w-pad">
    <div class="w-eyebrow">Hoopstack</div>
    <h1 class="w-h1">This workout link isn't valid</h1>
    <p class="w-sub">Ask your coach for a fresh link.</p>
  </div>`);
}
function renderError() {
  el(`<div class="w-center w-pad">
    <h1 class="w-h1">Couldn't load this workout</h1>
    <button class="w-btn w-btn-lg" id="w-retry">Retry</button>
  </div>`);
  $("#w-retry").onclick = boot;
}

// --- screen: Open (pOpen) ---
function renderOpen() {
  const drills = workout.drills || [];
  const rows = drills
    .map(
      (d, i) => `<li class="w-drill-row">
        <span class="w-drill-n">${i + 1}</span>
        <span class="w-drill-name">${escapeHtml(d.name || "Drill")}</span>
        <span class="w-drill-meta">${fmt(d.duration_min)}${
          d.players_needed ? ` · ${escapeHtml(d.players_needed)}p` : ""
        }</span>
      </li>`
    )
    .join("");
  el(`<div class="w-screen">
    <div class="w-eyebrow">Today's focus</div>
    <h1 class="w-h1">${escapeHtml(workout.focus || "Workout")}</h1>
    <div class="w-sub">${drills.length} drills · ${fmt(workout.total_min)} total</div>
    <ol class="w-list">${rows}</ol>
    <div class="w-actions">${
      drills.length
        ? `<button class="w-btn w-btn-lg" id="w-start">Start</button>`
        : `<div class="w-sub">No drills in this workout yet.</div>`
    }</div>
  </div>`);
  const startBtn = $("#w-start"); // absent when drills is empty (§5: degrade, never crash)
  if (startBtn) {
    let resume = loadIndex();
    // §7: a stale index past the end of this workout's drills is cleared, not silently kept.
    if (resume != null && resume >= drills.length) {
      clearProgress();
      resume = null;
    }
    startBtn.onclick = () => goto(resume != null ? resume : 0);
  }
}

// --- navigation (manual advance, P5) ---
function goto(i) {
  index = i;
  saveIndex(i);
  renderDrill();
}
function afterDrill() {
  if (index >= workout.drills.length - 1) return renderComplete();
  renderRest();
}

// --- screen: Drill (pDrill) ---
function renderDrill() {
  const d = workout.drills[index];
  const total = workout.drills.length;
  el(`<div class="w-screen">
    <div class="w-eyebrow">Drill ${index + 1} of ${total}</div>
    <h1 class="w-h1">${escapeHtml(d.name || "Drill")}</h1>
    ${d.players_needed ? `<div class="w-sub">${escapeHtml(d.players_needed)} player${d.players_needed > 1 ? "s" : ""}</div>` : ""}
    <div class="w-timer">${fmt(d.duration_min)}</div>
    ${d.description ? `<div class="w-block"><div class="w-label">What</div><p>${escapeHtml(d.description)}</p></div>` : ""}
    ${d.rationale ? `<div class="w-block"><div class="w-label">Why</div><p>${escapeHtml(d.rationale)}</p></div>` : ""}
    <div class="w-actions">
      ${d.is_cue_drill
        ? `<button class="w-btn w-btn-lg" id="w-cue">Start cues</button>`
        : `<button class="w-btn w-btn-lg" id="w-done">Done</button>`}
    </div>
  </div>`);
  if (d.is_cue_drill) {
    $("#w-cue").onclick = () => renderCue("ready");
  } else {
    $("#w-done").onclick = afterDrill;
  }
}

// --- screen: Cue / Live Cue Series (pCue), only for is_cue_drill (P6) ---
const CUES = ["RIGHT", "LEFT", "SHOOT"];
let cueTimer = null;
let wakeLock = null;

async function requestWake() {
  try {
    if ("wakeLock" in navigator && !wakeLock) {
      wakeLock = await navigator.wakeLock.request("screen");
    }
  } catch (_) {}
}
function releaseWake() {
  try { if (wakeLock) wakeLock.release(); } catch (_) {}
  wakeLock = null;
}
function vibrate() {
  try { if ("vibrate" in navigator) navigator.vibrate(60); } catch (_) {}
}
function speak(text) {
  try {
    if (!("speechSynthesis" in window)) return;
    const u = new SpeechSynthesisUtterance(text);
    u.rate = 1.1;
    speechSynthesis.cancel();
    speechSynthesis.speak(u);
  } catch (_) {}
}
function clearCueTimer() {
  if (cueTimer) { clearTimeout(cueTimer); cueTimer = null; }
}

function renderCue(phase, cue) {
  const d = workout.drills[index];
  const total = workout.drills.length;
  const stage =
    phase === "waiting"
      ? `<div class="w-cue-wait">…</div>`
      : phase === "show"
      ? `<div class="w-cue-show">${cue}</div>`
      : `<button class="w-cue-call" id="w-call">Call cue</button>`;
  el(`<div class="w-screen">
    <div class="w-eyebrow">Live Cue Series · ${index + 1} of ${total}</div>
    <h1 class="w-h1">${escapeHtml(d.name || "Read & react")}</h1>
    <div class="w-cue-stage">${stage}</div>
    <div class="w-actions">
      ${phase === "show" ? `<button class="w-btn w-btn-lg" id="w-again">Call again</button>` : ""}
      <button class="w-btn w-btn-ghost" id="w-cdone">Done</button>
    </div>
  </div>`);
  requestWake();
  if (phase === "ready") $("#w-call").onclick = callCue;
  if (phase === "show") $("#w-again").onclick = callCue;
  $("#w-cdone").onclick = () => {
    clearCueTimer();
    releaseWake();
    afterDrill();
  };
}

function callCue() {
  renderCue("waiting");
  clearCueTimer();
  const delay = 600 + Math.floor(Math.random() * 1600); // 0.6–2.2s random (P6)
  cueTimer = setTimeout(() => {
    const cue = CUES[Math.floor(Math.random() * CUES.length)];
    renderCue("show", cue);
    speak(cue);
    vibrate();
  }, delay);
}

// --- screen: Rest (pRest) ---
function renderRest() {
  const next = workout.drills[index + 1];
  el(`<div class="w-screen">
    <div class="w-eyebrow">Rest</div>
    <div class="w-timer">0:30</div>
    <div class="w-sub">Next: ${escapeHtml((next && next.name) || "—")}</div>
    <div class="w-actions"><button class="w-btn w-btn-lg" id="w-skip">Skip rest</button></div>
  </div>`);
  $("#w-skip").onclick = () => goto(index + 1);
}

// --- screen: Complete (pComplete) ---
function renderComplete() {
  clearProgress();
  const recap = (workout.drills || [])
    .map((d) => `<li class="w-recap">${escapeHtml(d.name || "Drill")}</li>`)
    .join("");
  el(`<div class="w-screen">
    <div class="w-eyebrow">Session complete</div>
    <h1 class="w-h1">${escapeHtml(workout.focus || "Nice work")}</h1>
    <ol class="w-list">${recap}</ol>
    <div class="w-actions"><button class="w-btn w-btn-lg" id="w-restart">Back to start</button></div>
  </div>`);
  $("#w-restart").onclick = () => {
    index = 0;
    renderOpen();
  };
}

boot();
