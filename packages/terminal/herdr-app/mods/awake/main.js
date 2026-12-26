// Keeping the Mac awake with Awake (packages/desktop/awake), the menu-bar cup: both control the same activation.
// ctrl-b shift-a and sidebar-footer's cup run awake.toggle; its right-click menu (term-menu) runs awake.on:<time>,
// awake.agents and awake.off. No UI: a zero-size block keeps one copy shown for keys, also with the sidebar hidden.
// Awake's state file goes to shared("awake.state") for the cup. While "agents" is on and an agent of this computer
// works, it asks Awake for 5 more minutes each minute: if Herdr dies or the agents finish, the Mac may sleep again
// within 5 minutes. The limits (12 hours, battery) are Awake's.
import { View, div } from "gpui-kit";
import { agents, exec, home, nextCommand, notify, readTextFile, shared, setShared } from "herdr";
import { KEY, OFF, argv, parseState, same, working } from "./model.js";

const APP = "/Applications/Awake.app/Contents/MacOS/Awake";
const FILE = () => `${home()}/Library/Application Support/Awake/state.json`;
const ok = (cmd, args) => exec(cmd, args, { timeout: 3000 }).then((r) => r.code === 0, () => false);

async function read() {
  if (!(await ok("/bin/test", ["-x", APP]))) return { ...OFF, installed: false };
  const s = parseState(await readTextFile(FILE()).catch(() => null));
  // A crash leaves the file behind.
  return s.pid && !(await ok("/bin/kill", ["-0", String(s.pid)])) ? OFF : s;
}

export default class Awake extends View {
  init(_props, cx) {
    this.said = null;
    this.renewed = 0;
    this.busy = false;
    cx.spawn(async () => {
      for (;;) {
        const name = await nextCommand();
        await this.command(name).catch((e) => console.warn(`awake ${name}: ${e?.message ?? e}`));
      }
    });
    cx.timer.every(2000, () => {
      if (this.busy) return;
      this.busy = true;
      this.tick().catch((e) => console.warn(`awake: ${e?.message ?? e}`)).finally(() => { this.busy = false; });
    });
  }

  async command(name) {
    const args = argv(name);
    if (!args) return console.warn(`awake: unknown command "${name}"`);
    const before = await read();
    if (!before.installed) return notify({ title: "Awake", body: "Awake is not installed.", level: "warning" });
    const r = await exec(APP, args, { timeout: 20000 });
    if (r.code !== 0) {
      this.said = r.stderr.trim();
      notify({ title: "Awake", body: this.said || "It did not answer.", level: "warning" });
    }
    this.renewed = 0;
    await this.tick();
  }

  async tick() {
    let s = await read();
    if (s.agents && working(agents()) && Date.now() - this.renewed >= 60000) {
      this.renewed = Date.now();
      await exec(APP, ["renew"], { timeout: 10000 });
      s = await read();
    }
    // Refused, or stopped by itself: say so once.
    if (s.reason && s.reason !== this.said) notify({ title: "Awake", body: s.reason, level: "warning" });
    this.said = s.reason;
    if (!same(s, shared(KEY))) setShared(KEY, s);
  }

  render() {
    return div();
  }
}
