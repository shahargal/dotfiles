// The keep-awake cup's text, from what mods/awake shares. No app imports: runs in plain node.
export const KEY = "awake.state";

export function left(ms) {
  const m = Math.max(1, Math.ceil(ms / 60000));
  return m < 60 ? `${m}m` : m % 60 ? `${Math.floor(m / 60)}h${String(m % 60).padStart(2, "0")}` : `${m / 60}h`;
}

// The cup: { on, label, tip }. `label` is the time left, or "agents" while only they keep the Mac awake.
export function cup(state, now) {
  const s = state ?? { installed: true };
  if (!s.installed) return { on: false, label: "", tip: "Awake is not installed" };
  const on = Boolean(s.active && s.until > now);
  const more = "Right-click for more";
  if (on && s.onlyAgents) return { on, label: "agents", tip: `Keeping the Mac awake while agents work. Click to stop. ${more}` };
  if (on) return { on, label: left(s.until - now), tip: `Keeping the Mac awake, ${left(s.until - now)} left. Click to stop. ${more}` };
  const why = s.reason ? `${s.reason} ` : "";
  if (s.agents) return { on, label: "auto", tip: `${why}Keeps the Mac awake when an agent works. ${more}` };
  return { on, label: "", tip: `${why}Keep the Mac awake. ${more}` };
}
