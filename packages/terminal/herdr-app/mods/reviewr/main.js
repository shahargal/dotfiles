// ctrl-b g (keys.json `reviewr.toggle`): open or close reviewr to the right of the focused pane, in
// the git root of its folder. Same as Rex's reviewr_toggle and herdr's persiyanov.reviewr.toggle.
import { View, div } from "gpui-kit";
import { focused, panes, exec, home, run, notify, nextCommand, theme, themes } from "herdr";

const NAME = "reviewr";
const START = 'cd "$1" && exec "$HOME/.local/bin/herdr-reviewr" --theme "$2"';
// Reviewr's own theme, to match the app's; one already open keeps the theme it started with.
const reviewrTheme = () => (themes().find((t) => t.colors.background === theme().background)?.light ? "catppuccin-latte" : "catppuccin");
const sleep = (cx, ms) => cx.sleep(ms);

async function toggle(cx) {
  const f = focused();
  if (!f?.tab) return;
  const inTab = () => panes().filter((p) => p.tab === f.tab);
  const open = inTab().find((p) => p.name === NAME);
  if (open) return run("pane.close", { pane: open.pane });
  if (!f.pane) return;

  const cwd = f.cwd ?? home();
  const top = await exec("git", ["-C", cwd, "rev-parse", "--show-toplevel"]).catch(() => null);
  const dir = top?.code === 0 ? top.stdout.trim() : cwd;
  const before = new Set(inTab().map((p) => p.pane));
  run("pane.split", { pane: f.pane, direction: "right", size: 0.3, argv: ["/bin/sh", "-c", START, "sh", dir, reviewrTheme()] });
  // The command returns no id: the new pane is the one that wasn't there. Its name is how the next
  // press finds it.
  for (let i = 0; i < 40; i++) {
    const made = inTab().find((p) => !before.has(p.pane));
    if (made) return run("pane.rename", { pane: made.pane, name: NAME });
    await sleep(cx, 50);
  }
}

// No UI: a zero-size block in the layout keeps one copy shown so it gets key commands.
export default class Reviewr extends View {
  init(_props, cx) {
    cx.spawn(async (cx) => {
      for (;;) {
        const name = await nextCommand();
        try {
          if (name === "toggle") await toggle(cx);
          else console.warn(`reviewr: unknown command "${name}"`);
        } catch (e) {
          notify({ title: "Reviewr", body: String(e?.message ?? e), level: "error" });
        }
      }
    });
  }

  render() {
    return div();
  }
}
