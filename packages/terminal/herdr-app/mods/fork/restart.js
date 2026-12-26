// Restarting an agent in place (pure): F8 in a Claude, Codex or Grok pane (nvim-aware hands it
// fork.restart:<terminal>) ends the agent, its shell comes back, and this types the
// command that resumes the same chat into it: new settings, hooks, plugins and binary,
// same conversation, same pane.
import { configDir } from "./agent-model/fork.js";

export const AGENTS = ["claude", "codex", "grok"];

const base = (p) => String(p ?? "").split("/").pop();

/** Shell-quotes one word for zsh/bash. */
export const shq = (s) => (/^[A-Za-z0-9_\/.,:@%+=-]+$/.test(String(s)) ? String(s) : `'${String(s).replace(/'/g, `'\\''`)}'`);

/**
 * Which agent `t` (an `hc get --json` record) runs in front of its shell, else null: the
 * conversation it names (`session`) must be one of AGENTS', and its foreground process
 * that agent (not the shell it started from, nor whatever ran there after it exited).
 */
export function runningAgent(t, programKey = null) {
  const agent = t?.session?.agent;
  if (!AGENTS.includes(agent) || !t.session.id) return null;
  const fg = t.foreground;
  if (!fg?.pid || fg.pid === t.pid) return null;
  const front = base(fg.argv?.[0]);
  return front === agent || programKey === agent ? agent : null;
}

/** The variable naming each agent's settings folder (Claude's comes from its transcript). */
export const HOME_VAR = { codex: "CODEX_HOME", grok: "GROK_HOME" };

/** The Grok chat running in `t` (a terminals() entry), else null. A Claude label can outlive its claude. */
export function grokChat(t) {
  return t?.session?.agent === "grok" && t.program?.key === "grok" ? t.session.id || null : null;
}

/** The argv of a fork of Grok chat `id`: Grok copies it as last saved and picks the fork's id. */
export function grokForkArgv(id, { agentHome = null, home = "" } = {}) {
  const env = agentHome && agentHome !== `${home}/.grok` ? ["env", `GROK_HOME=${agentHome}`] : [];
  return [...env, "grok", "--fork", id];
}

/**
 * The line typed into the shell to resume the chat. Claude's account is the transcript's config
 * dir (a non-default one is passed on, as fork's accountEnv does); Codex's and Grok's
 * are the CODEX_HOME / GROK_HOME (`agentHome`) the process ran with. A prefix assignment, not `env`, so the shell's claude()/codex() wrappers run.
 */
export function resumeLine(agent, { id, folder = null, transcript = null, agentHome = null, home = "" }) {
  const cd = folder ? `cd -- ${shq(folder)} && ` : "";
  if (agent === "claude") {
    const dir = configDir(transcript);
    const env = dir && dir !== `${home}/.claude` ? `CLAUDE_CONFIG_DIR=${shq(dir)} ` : "";
    return `${cd}${env}claude --resume ${shq(id)}`;
  }
  if (agent === "codex") {
    const env = agentHome && agentHome !== `${home}/.codex` ? `CODEX_HOME=${shq(agentHome)} ` : "";
    return `${cd}${env}codex resume ${shq(id)}`;
  }
  if (agent === "grok") {
    const env = agentHome && agentHome !== `${home}/.grok` ? `GROK_HOME=${shq(agentHome)} ` : "";
    return `${cd}${env}grok --resume ${shq(id)}`;
  }
  return null;
}
