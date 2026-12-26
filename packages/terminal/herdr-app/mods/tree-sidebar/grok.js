// Grok chats in the sidebar (pure but for `now`): its subagents come from the status records
// Grok reports to the core (OSC 7501, terminals()' `records`), and its hover card from the
// file its hook keeps (packages/agents/grok/herdr-peek.sh). Claude's come from its transcript.
import * as timing from "./agent-model/timing.js";

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i;

/** Whether `t` (a terminals() entry) runs Grok now. A Claude label can outlive its claude. */
export const runsGrok = (t) => t?.program?.key === "grok";

/** The file with the last prompt and reply of the Grok chat in `t`, or null. */
export function grokPeekFile(t, home) {
  const s = t?.session;
  return runsGrok(t) && s?.agent === "grok" && UUID.test(s.id ?? "") ? `${home}/.local/state/herdr-app/grok-peeks/${s.id}.json` : null;
}

const str = (v) => (typeof v === "string" && v.trim() ? v : null);

/** That file's text in the shape of peek.js' parsePeek, or null. */
export function parseGrokPeek(text) {
  let o;
  try { o = JSON.parse(text ?? ""); } catch { return null; }
  if (!o || typeof o !== "object") return null;
  return {
    title: null, prompt: str(o.prompt), reply: str(o.reply), replyAt: Number.isFinite(o.replyAt) ? o.replyAt : null,
    recap: null, recapAt: null, model: null, context: null, cwd: str(o.cwd), branch: null,
  };
}

const STATE = { done: "done", error: "failed" }; // any other word: still at it

/**
 * Follows the subagents of the Grok terminals. Grok clears its records when a turn ends, so an
 * ended one stays as done for `lingerMs`, like Claude's. Same snapshot shape as activity.js.
 */
export function makeGrokActivity({ now = Date.now, lingerMs = 30000 } = {}) {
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
      for (const address of tracked.keys()) if (!present.has(address)) tracked.delete(address);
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
      // No history is kept: the history button shows the same rows.
      return { current: rows, history: rows, shells: [], historyShells: [], hasRunning: rows.some((r) => r.state === "running") };
    },
  };
}
