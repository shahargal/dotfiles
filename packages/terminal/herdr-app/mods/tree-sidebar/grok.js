// Grok chats in the sidebar (pure but for `now`): its subagents come from the status records
// Grok reports to the core (OSC 7501, terminals()' `records`), and its hover card from the
// file its hook keeps (packages/agents/grok/herdr-peek.sh). Claude's come from its transcript.
// Its background commands are in that file too; the card's model and context come from its
// status line (packages/agents/grok/statusline.sh), and fork links from grok-forks.tsv.
import * as timing from "./agent-model/timing.js";

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

/** Whether `t` (a terminals() entry) runs Grok now. A Claude label can outlive its claude. */
export const runsGrok = (t) => t?.program?.key === "grok";

/** The id of the Grok chat in `t`, or null. */
export function grokId(t) {
  const s = t?.session;
  return runsGrok(t) && s?.agent === "grok" && UUID.test(s.id ?? "") ? s.id : null;
}

const state = (home) => `${home}/.local/state/herdr-app`;
/** What the hook and the status line keep of Grok chat `id`, and the forks of all chats. */
export const grokPeekFile = (id, home) => `${state(home)}/grok-peeks/${id}.json`;
export const grokStatusFile = (id, home) => `${state(home)}/grok-status/${id}.json`;
export const grokForksFile = (home) => `${state(home)}/grok-forks.tsv`;

/**
 * terminals() for the card's fork links: they know a running chat by a transcript label, so a
 * Grok one gets its link's path (grok/<id>.jsonl, as in grok-forks.tsv).
 */
export function withGrokLinks(terminals) {
  return (terminals ?? []).map((t) => (runsGrok(t) ? { ...t, labels: { ...t.labels, "claude.transcript": grokId(t) ? `grok/${grokId(t)}.jsonl` : null } } : t));
}

const json = (text) => {
  try { const o = JSON.parse(text ?? ""); return o && typeof o === "object" ? o : null; } catch { return null; }
};

const str = (v) => (typeof v === "string" && v.trim() ? v : null);

/** The texts of the first two files in the shape of peek.js' parsePeek, or null. */
export function parseGrokPeek(text, statusText) {
  const st = json(statusText);
  const o = json(text) ?? (st ? {} : null);
  if (!o) return null;
  return {
    title: null, prompt: str(o.prompt), reply: str(o.reply), replyAt: Number.isFinite(o.replyAt) ? o.replyAt : null,
    recap: null, recapAt: null, model: str(st?.model), context: Number.isFinite(st?.context) ? st.context : null, cwd: str(o.cwd), branch: null,
  };
}

/** The background commands in the hook's file: [{ id, kind, text, at }]. */
export function parseBackground(text) {
  const list = json(text)?.background;
  return (Array.isArray(list) ? list : []).filter((b) => b?.id != null)
    .map((b) => ({ id: String(b.id), kind: b.type === "monitor" ? "monitor" : "shell", text: str(b.text) ?? "background command", at: Number.isFinite(b.at) ? b.at : null }));
}

const STATE = { done: "done", error: "failed" }; // any other word: still at it

/**
 * Follows the subagents of the Grok terminals. Grok clears its records when a turn ends, so an
 * ended one stays as done for `lingerMs`, like Claude's. Same snapshot shape as activity.js.
 */
export function makeGrokActivity({ now = Date.now, lingerMs = 30000 } = {}) {
  const shells = new Map(); // address -> Map(id -> { id, kind, text, at, endedAt })
  const tracked = new Map(); // address -> Map(record id -> { id, parent, title, state, startedAt, endedAt })
  return {
    sync(terminals) {
      const t = now();
      const present = new Set();
      for (const term of terminals ?? []) {
        if (!runsGrok(term)) continue;
        present.add(term.address);
        const first = !tracked.has(term.address);
        if (first) tracked.set(term.address, new Map());
        const subs = tracked.get(term.address);
        const records = term.records ?? {};
        for (const [id, r] of Object.entries(records)) {
          if (!id.includes("/")) continue; // a session's own record, not a subagent's
          const state = STATE[r?.state] ?? "running";
          // Already there when the sidebar loaded: when it started is unknown.
          const s = subs.get(id) ?? { id, parent: id.slice(0, id.lastIndexOf("/")), startedAt: first ? null : t, endedAt: null };
          s.title = str(r?.title) ?? s.title ?? "";
          if (state === "running") s.endedAt = null;
          else s.endedAt ??= t;
          s.state = state;
          subs.set(id, s);
        }
        for (const [id, s] of subs) {
          if (!(id in records) && s.state === "running") { s.state = "done"; s.endedAt = t; }
          if (s.endedAt !== null && t - s.endedAt >= lingerMs) subs.delete(id);
        }
      }
      for (const address of tracked.keys()) if (!present.has(address)) { tracked.delete(address); shells.delete(address); }
      for (const list of shells.values()) for (const [id, s] of list) if (s.endedAt !== null && t - s.endedAt >= lingerMs) list.delete(id);
    },

    /** The background commands Grok in `address` last listed (parseBackground). Returns whether anything changed. */
    background(address, list) {
      if (!tracked.has(address)) return false;
      const had = shells.get(address) ?? new Map();
      shells.set(address, had);
      let changed = false;
      for (const b of list) if (!had.has(b.id) || had.get(b.id).endedAt !== null) { had.set(b.id, { ...b, endedAt: null }); changed = true; }
      const ids = new Set(list.map((b) => b.id));
      for (const s of had.values()) if (!ids.has(s.id) && s.endedAt === null) { s.endedAt = now(); changed = true; }
      return changed;
    },

    /** The rows under the agent, or null when `address` doesn't run Grok. */
    snapshot(address) {
      const subs = tracked.get(address);
      if (!subs) return null;
      const t = now();
      const rows = [];
      const add = (parent, depth) => {
        for (const s of subs.values()) {
          if ((subs.has(s.parent) ? s.parent : null) !== parent) continue;
          rows.push({ id: s.id, depth, kind: "general-purpose", description: s.title || "subagent", state: s.state, timing: timing.rowTiming(s.state, s.startedAt, s.endedAt, t) });
          add(s.id, Math.min(depth + 1, 3));
        }
      };
      add(null, 0);
      const sh = [...(shells.get(address)?.values() ?? [])].map((s) => {
        const state = s.endedAt === null ? "running" : "done";
        return { id: s.id, kind: s.kind, command: s.text, description: s.text, state, timing: timing.rowTiming(state, s.at, s.endedAt, t) };
      });
      // No history is kept: the history button shows the same rows.
      return { current: rows, history: rows, shells: sh, historyShells: sh, hasRunning: [...rows, ...sh].some((r) => r.state === "running") };
    },
  };
}
