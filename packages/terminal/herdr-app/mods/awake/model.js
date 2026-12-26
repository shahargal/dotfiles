// What the awake mod knows about Awake, without the app: runs in plain node.
export const KEY = "awake.state";
export const OFF = { installed: true, active: false, until: null, agents: false, onlyAgents: false, reason: null, pid: null };

// Awake's state file (null when absent) as the shared value. `until`: epoch milliseconds.
export function parseState(text) {
  try {
    const s = JSON.parse(text);
    if (!s || typeof s !== "object" || !Number.isInteger(s.pid)) return OFF;
    return { installed: true, active: s.active === true, until: typeof s.until === "number" ? Math.round(s.until * 1000) : null,
      agents: s.agents === true, onlyAgents: s.onlyAgents === true, reason: typeof s.reason === "string" ? s.reason : null, pid: s.pid };
  } catch {
    return OFF;
  }
}

export const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// A command of this mod as Awake's arguments, or null: "toggle", "off", "agents", "on", "on:4h".
export function argv(name) {
  if (["toggle", "off", "agents", "on"].includes(name)) return [name];
  const m = /^on:(\d+[smh])$/.exec(name);
  return m ? ["on", "--for", m[1]] : null;
}

// Agents of this computer that work now. One on another machine ("machine/t1") goes on without this Mac.
export const working = (agents) => agents.some((a) => a.status === "working" && !a.address.includes("/"));
