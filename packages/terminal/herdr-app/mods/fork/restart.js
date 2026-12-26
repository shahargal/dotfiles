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

/** What Grok's hook (packages/agents/grok/herdr-peek.sh) keeps of chat `id`: { mode, cwd, … }. */
export const grokPeekPath = (id, home) => `${home}/.local/state/herdr-app/grok-peeks/${id}.json`;

// The permission mode its hook last saw, as grok's flag; none known: Grok's own default.
const MODES = ["default", "auto", "plan", "bypassPermissions"];
const modeFlag = (mode) => (MODES.includes(mode) ? ["--permission-mode", mode] : []);

/** The id in a Grok link's "transcript" (grok/<id>.jsonl, a grok-forks.tsv column), else null. */
export const grokLink = (transcript) => /^grok\/([0-9a-f-]{36})\.jsonl$/i.exec(transcript ?? "")?.[1] ?? null;

/**
 * The argv of a fork of Grok chat `id`: Grok copies it as last saved and picks the fork's id, so
 * the hook records the lineage from HERDR_GROK_FORK (`launch`: a random id for this fork).
 */
export function grokForkArgv(id, { launch, mode = null, agentHome = null, home = "" }) {
  const env = agentHome && agentHome !== `${home}/.grok` ? [`GROK_HOME=${agentHome}`] : [];
  return ["env", `HERDR_GROK_FORK=${id}:${launch}`, ...env, "grok", ...modeFlag(mode), "--fork", id];
}

/** The argv that reopens Grok chat `id`. */
export const grokResumeArgv = (id, { mode = null } = {}) => ["grok", ...modeFlag(mode), "--resume", id];

/**
 * The line typed into the shell to resume the chat. Claude's account is the transcript's config
 * dir (a non-default one is passed on, as fork's accountEnv does); Codex's and Grok's
 * are the CODEX_HOME / GROK_HOME (`agentHome`) the process ran with. A prefix assignment, not `env`, so the shell's claude()/codex() wrappers run.
 */
export function resumeLine(agent, { id, folder = null, transcript = null, agentHome = null, mode = null, home = "" }) {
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
    return `${cd}${env}${["grok", ...modeFlag(mode), "--resume"].join(" ")} ${shq(id)}`;
  }
  return null;
}
