-- Rex config: mirrors the herdr keybinds in ../herdr/common-config.toml
--
-- Syntax cheatsheet:
--   rex.bind(KEY, ACTION, ARGS?)     ACTION = client action name or rex.action name
--   key sequences use ">" e.g. "ctrl+b>w"; punctuation is literal ("alt+,")
--   rex.action{ name=, title=, run=function(ctx) ... end }
--     ctx has session_id / block_id; rex.client.queue(name, args) performs a
--     client action, rex.call(method, args) calls the server API.
--
-- Validate: rex config check   Apply: rex config reload (or prefix+r)
-- Inspect:  rex -C <client> keymap   List actions: rex -C <client> actions

local P = "ctrl+b>" -- herdr prefix
local HOME = os.getenv("HOME")
local REX_BIN = HOME .. "/.local/bin/rex" -- follows Rex updates

-- Resume Claude Code (claude --resume <uuid>) when Rex restores a session
rex.set("resume.trust.claude.dir", { "~/workspace", "~/dotfiles" })

-- Codex's standalone install reports its resume command with the full binary
-- path (~/.codex/packages/standalone/releases/<ver>/bin/codex resume <uuid>),
-- which the built-in `codex` rule (bare "codex") doesn't match: no_rule.
-- Rules need literal paths, so list the installed releases at load time
-- (re-read on every boot / prefix+r; old releases stay on disk).
do
  local codex_bins = {}
  local out = rex.exec{ "/bin/sh", "-c", 'ls -d "$HOME"/.codex/packages/standalone/releases/*/bin/codex 2>/dev/null' }
  for path in string.gmatch(out.stdout or "", "[^\n]+") do codex_bins[#codex_bins + 1] = path end
  if #codex_bins > 0 then
    rex.set("resume.trust.codex-standalone", {
      command = { codex_bins, "resume", rex.match.uuid },
      env = { CODEX_HOME = "keep" },
    })
  end
end

-- Cursor's agent doesn't report itself; ~/.cursor/rex-status.sh reports
-- `agent|cursor-agent --resume <chat id>` for it from Cursor's hooks.
rex.set("resume.trust.cursor", {
  command = { { "agent", "cursor-agent" }, "--resume", rex.match.uuid },
})

-- Grok reports its status itself but not its resume command;
-- ~/.grok/rex-resume.sh reports `grok --resume <session id>` from Grok's hooks.
rex.set("resume.trust.grok", {
  command = { "grok", "--resume", rex.match.uuid },
})

local function bind(key, action, args)
  rex.bind(key, action, args)
end

---------------------------------------------------------------------------
-- Panes
---------------------------------------------------------------------------
bind("alt+e", "pane.split.right") -- herdr split_vertical
bind("alt+o", "pane.split.down")  -- herdr split_horizontal
bind("alt+w", "pane.close")
bind("alt+z", "pane.zoom")

local dirs = {
  { key = "h", arrow = "left",  dir = "left"  },
  { key = "j", arrow = "down",  dir = "down"  },
  { key = "k", arrow = "up",    dir = "up"    },
  { key = "l", arrow = "right", dir = "right" },
}

for _, d in ipairs(dirs) do
  -- focus: ctrl+hjkl and alt+arrows
  bind("ctrl+" .. d.key, "pane.focus", { direction = d.dir })
  bind("alt+" .. d.arrow, "pane.focus", { direction = d.dir })
  -- swap: prefix+shift+hjkl and prefix+shift+arrows (Rex moves the pane rather than swapping)
  bind(P .. "shift+" .. d.key, "pane.move." .. d.dir)
  bind(P .. "shift+" .. d.arrow, "pane.move." .. d.dir)
  -- tmux's move-pane: prefix+alt+shift+hjkl (and arrows); same Rex action
  bind(P .. "alt+shift+" .. d.key, "pane.move." .. d.dir)
  bind(P .. "alt+shift+" .. d.arrow, "pane.move." .. d.dir)
  -- resize: prefix+ctrl+hjkl and prefix+ctrl+arrows
  bind(P .. "ctrl+" .. d.key, "pane.resize", { direction = d.dir, amount = 1 })
  bind(P .. "ctrl+" .. d.arrow, "pane.resize", { direction = d.dir, amount = 1 })
end

---------------------------------------------------------------------------
-- Tabs (Rex windows)
---------------------------------------------------------------------------
bind("alt+t", "client.tab.new")
bind("alt+shift+w", "client.tab.close")

-- Rex's own client.tab.goto/next/previous count tabs across the whole
-- sidebar, so with one tab per session they jump between sessions. These
-- stay inside the current session, like herdr's tabs.

-- The session's windows (tabs) in order, and the index of the current one.
local function session_tabs(ctx)
  local view = rex.call("session.view", { session_id = ctx.session_id })
  local wins = (view and view.windows) or {}
  local cur = 1
  for i, w in ipairs(wins) do
    if w.window_id == view.active_window_id then cur = i end
  end
  if ctx.block_id then
    for i, w in ipairs(wins) do
      for _, b in ipairs(w.blocks or {}) do
        if b.block_id == ctx.block_id then cur = i end
      end
    end
  end
  return wins, cur
end

local function show_tab(ctx, w)
  rex.call("session.focus_window", { session_id = ctx.session_id, window_id = w.window_id })
  rex.client.queue("session.select", { session_id = ctx.session_id, window_id = w.window_id })
end

local function tab_action(name, title, fn)
  rex.action{ name = name, title = title, run = function(ctx)
    if not ctx.session_id then return true end
    local wins, cur = session_tabs(ctx)
    if #wins > 0 then fn(ctx, wins, cur) end
    return true
  end }
end

tab_action("session_tab_prev", "Previous Tab in Session", function(ctx, wins, cur)
  show_tab(ctx, wins[(cur - 2) % #wins + 1])
end)
tab_action("session_tab_next", "Next Tab in Session", function(ctx, wins, cur)
  show_tab(ctx, wins[cur % #wins + 1])
end)
tab_action("session_tab_move_back", "Move Tab Backward in Session", function(ctx, wins, cur)
  if cur > 1 then
    rex.call("session.move_window", { session_id = ctx.session_id,
      window_id = wins[cur].window_id, before_window_id = wins[cur - 1].window_id })
  end
end)
tab_action("session_tab_move_fwd", "Move Tab Forward in Session", function(ctx, wins, cur)
  if cur < #wins then
    -- before the window after next, or to the end
    local after = wins[cur + 2]
    rex.call("session.move_window", { session_id = ctx.session_id,
      window_id = wins[cur].window_id, before_window_id = after and after.window_id or nil })
  end
end)

bind("alt+,", "session_tab_prev")
bind("alt+.", "session_tab_next")
bind("alt+shift+,", "session_tab_move_back")
bind("alt+shift+.", "session_tab_move_fwd")

for i = 1, 9 do
  tab_action("session_tab_" .. i, "Go to Tab " .. i .. " in Session", function(ctx, wins)
    if wins[i] then show_tab(ctx, wins[i]) end
  end)
  bind("alt+" .. i, "session_tab_" .. i)
end

---------------------------------------------------------------------------
-- Workspaces (Rex sessions)
---------------------------------------------------------------------------
bind(P .. "shift+n", "session.new")
bind(P .. "w", "session.switch")
bind(P .. "x", "session.close")
-- Switching with these keys (and through the ez rex plugin) expands the
-- session you land on but leaves the others as they are; prefix+z folds the
-- rest by hand.
-- PR status icons in session labels (herdr-pr-tracker's $pr_status):
-- see the ez rex plugin's rex-pr-badges. Refreshed (throttled) on switching
-- with these keys, now on prefix+shift+p, and every 2 min by a watcher
-- started here.
local PR_BADGES = HOME .. "/Library/Application Support/ez/plugins/rex-local/rex-pr-badges"

-- Run argv in the background. rex.exec.start's process dies with the script,
-- so detach it through a shell instead.
local function spawn(argv)
  local cmd = { "/bin/sh", "-c", 'nohup "$@" >/dev/null 2>&1 </dev/null &', "sh" }
  for _, a in ipairs(argv) do cmd[#cmd + 1] = a end
  rex.exec(cmd, { timeout = 5 })
end

local function refresh_pr_badge(sid, force)
  local argv = { PR_BADGES, "--session", sid }
  if force then argv[#argv + 1] = "--force" end
  spawn(argv)
  spawn({ PR_BADGES, "--watch" }) -- no-op while one is running
end

local function show_session(sid)
  rex.client.queue("session.select", { session_id = sid })
  rex.client.queue("session.expand", { session_id = sid })
  refresh_pr_badge(sid)
end

-- PR tracker pane (herdr-pr-tracker's widget), same keys as herdr:
--   prefix+p        toggle the pane: a full-height column on the right of the tab
--   prefix+shift+p  refresh the pane and this session's PR icons
--   prefix+ctrl+p   switch view (My PRs <-> Awaiting Review), opening the pane
-- The pane polls GitHub itself; refresh and view are files it reads each tick,
-- shared with herdr's copy. HERDR_BIN_PATH=false keeps it from touching herdr.
local PR_TRACKER = HOME .. "/workspace/personal/herdr-pr-tracker"
local PR_PANE_LABEL = "prs"
local PR_ENV = {
  "/usr/bin/env",
  "PATH=" .. HOME .. "/.bun/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",
  "HERDR_BIN_PATH=/usr/bin/false",
  "PR_TRACKER_NO_OPEN=1",
}

local function pr_cmd(...)
  local cmd = {}
  for _, a in ipairs(PR_ENV) do cmd[#cmd + 1] = a end
  for _, a in ipairs({ ... }) do cmd[#cmd + 1] = a end
  return cmd
end

-- The tiled layer of the window holding block_id, and the PR pane in it.
local function pr_pane(ctx)
  local view = rex.call("session.view", { session_id = ctx.session_id })
  for _, win in ipairs((view and view.windows) or {}) do
    for _, layer in ipairs(win.layers or {}) do
      if layer.kind == "tiled" then
        local mine, pane = false, nil
        for _, b in ipairs(layer.blocks or {}) do
          if b.block_id == ctx.block_id then mine = true end
          if b.label == PR_PANE_LABEL then pane = b.block_id end
        end
        if mine then return layer, pane end
      end
    end
  end
end

-- A block touching the right edge of a layout node.
local function right_edge_block(node)
  if node.block_id then return node.block_id end
  local s = node.split
  if not s then return nil end
  return right_edge_block(s.direction == "horizontal" and s.after or s.before)
end

local function open_pr_pane(ctx, layer)
  local root = layer.layout or {}
  local anchor = (root.split and root.split.split_id) or root.block_id
  local left = right_edge_block(root)
  if not anchor or not left then return end
  local res = rex.call("session.new_split", {
    session_id = ctx.session_id,
    anchor_id = anchor, -- the whole tab, so the pane spans its full height
    direction = "horizontal",
    side = "after",
    layout = {
      block = {
        flavor = "com.superlogical.terminal.shell",
        label = PR_PANE_LABEL,
        options = { command = pr_cmd("bun", PR_TRACKER .. "/bin/pane.ts") },
      },
    },
  })
  -- new_split ignores ratio, and a resize made inside the action is undone
  -- when it returns, so a detached process resizes the border a moment later.
  local pane = res and res.block_ids and res.block_ids[1]
  if pane then
    local args = string.format(
      '{"session_id":"%s","before_block_id":"%s","after_block_id":"%s","direction":"horizontal","ratio":0.72}',
      ctx.session_id, left, pane)
    spawn({ "/bin/sh", "-c", 'sleep 0.3; exec "$0" --autostart=false api call session.resize_pane "$1"',
      REX_BIN, args })
  end
end

rex.action{
  name = "pr_pane_toggle",
  title = "Toggle PR Pane",
  run = function(ctx)
    local layer, pane = pr_pane(ctx)
    if pane then
      rex.call("block.close", { session_id = ctx.session_id, block_id = pane })
    elseif layer then
      open_pr_pane(ctx, layer)
    end
    return true
  end,
}

rex.action{
  name = "pr_refresh",
  title = "Refresh PR Status",
  run = function(ctx)
    spawn(pr_cmd("bun", PR_TRACKER .. "/bin/refresh.ts"))
    refresh_pr_badge(ctx.session_id, true)
    return true
  end,
}

rex.action{
  name = "pr_view_toggle",
  title = "Toggle PR View",
  run = function(ctx)
    rex.exec(pr_cmd("bun", PR_TRACKER .. "/bin/view.ts"), { timeout = 10 })
    local layer, pane = pr_pane(ctx)
    if layer and not pane then open_pr_pane(ctx, layer) end
    return true
  end,
}

-- herdr prefix+g: toggle reviewr (persiyanov.reviewr.toggle) beside this
-- pane, in the git repo of what it's running, same size as the reviewr split
-- rex-plugin opens in new ez sessions. A shell script because it needs a
-- block method (process cwd) that rex.call can't reach.
local REVIEWR_TOGGLE = [[
sid=$1 blk=$2 rex=$3
win=$("$rex" block ls -s "$sid" --json | jq -r --arg b "$blk" '.blocks[] | select(.block_id == $b) | .window_id')
old=$("$rex" block ls -s "$sid" --json | jq -r --arg w "$win" '.blocks[] | select(.window_id == $w and .label == "reviewr") | .block_id' | head -1)
if [ -n "$old" ]; then exec "$rex" block close "$old"; fi
dir=$("$rex" block call -b "$blk" process | jq -r '.foreground.cwd // .child.cwd // empty')
top=$(git -C "${dir:-$HOME}" rev-parse --show-toplevel 2>/dev/null) || top=${dir:-$HOME}
exec "$rex" split -s "$sid" -b "$blk" --split=right --ratio 30 --label reviewr -c "$top" -- "$HOME/.local/bin/herdr-reviewr"
]]

rex.action{
  name = "reviewr_toggle",
  title = "Toggle Reviewr",
  run = function(ctx)
    spawn({ "/usr/bin/env", "PATH=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin",
      "/bin/sh", "-c", REVIEWR_TOGGLE, "sh", ctx.session_id, ctx.block_id, REX_BIN })
    return true
  end,
}

bind(P .. "g", "reviewr_toggle")
bind(P .. "p", "pr_pane_toggle")
bind(P .. "shift+p", "pr_refresh")
bind(P .. "ctrl+p", "pr_view_toggle")

local function sessions()
  local res = rex.call("session.list")
  return (res and res.sessions) or {}
end

-- ctrl+, / ctrl+.: previous/next session in sidebar order, wrapping around
for _, step in ipairs({ { name = "previous", d = -1 }, { name = "next", d = 1 } }) do
  rex.action{
    name = "session_" .. step.name .. "_folded",
    title = "Go to " .. step.name .. " Session",
    run = function(ctx)
      local list = sessions()
      if #list == 0 then return true end
      local cur = 1
      for i, s in ipairs(list) do
        if s.session_id == ctx.session_id then cur = i end
      end
      show_session(list[(cur - 1 + step.d) % #list + 1].session_id)
      return true
    end,
  }
end
bind("ctrl+,", "session_previous_folded")
bind("ctrl+.", "session_next_folded")
-- Physical left Option (Karabiner swaps it to Cmd on the built-in keyboard)
-- + ,/. (the </> keys) does the same.
bind("cmd+,", "session_previous_folded")
bind("cmd+.", "session_next_folded")

-- ctrl+1..9: jump to the Nth session (server order = sidebar order)
for i = 1, 9 do
  rex.action{
    name = "goto_session_" .. i,
    title = "Go to Session " .. i,
    run = function()
      local s = sessions()[i]
      if s then show_session(s.session_id) end
      return true
    end,
  }
  bind("ctrl+" .. i, "goto_session_" .. i)
end

-- Sidebar: order is manual (rex session move / drag), like herdr. The ez rex
-- plugin's rex-sort-sessions only keeps each repo's sessions together under
-- its root session; prefix+s re-applies that after moving things by hand.
local SORT_SESSIONS = HOME .. "/Library/Application Support/ez/plugins/rex-local/rex-sort-sessions"
rex.action{
  name = "sort_sessions",
  title = "Sort Sessions by Repo",
  run = function()
    rex.exec({ SORT_SESSIONS }, { timeout = 30 })
    return true
  end,
}
rex.action{
  name = "expand_all_sessions",
  title = "Expand All Sessions",
  run = function()
    for _, s in ipairs(sessions()) do
      rex.client.queue("session.expand", { session_id = s.session_id })
    end
    return true
  end,
}
bind(P .. "s", "sort_sessions")
bind(P .. "z", "session.collapse_others")    -- fold every session but this one
bind(P .. "shift+z", "expand_all_sessions")
bind(P .. "a", "client.sidebar.activity.toggle")      -- sessions <-> agents
bind(P .. "shift+a", "client.sidebar.activity.by_priority")

---------------------------------------------------------------------------
-- UI / misc
---------------------------------------------------------------------------
bind("ctrl+m", "client.sidebar.toggle") -- if this eats Enter, switch to P.."m"
bind(P .. "r", "client.config.reload")
bind(P .. "space", "pane.go_to")        -- herdr-navigator -> Go to Anything
bind("alt+c", "copy_mode_start")        -- herdr copy_mode (keys: see Copy mode below)
bind(P .. "/", "client.find.open")

-- herdr-last-tab / herdr-navigator jump-back: Rex keeps a focus history
for _, k in ipairs({ "alt+`", "alt+=", "alt+-", P .. "-" }) do
  bind(k, "client.navigate.back")
end
bind(P .. "=", "client.navigate.forward")
bind(P .. "u", "session.undo_close")     -- reopen the pane closed last

---------------------------------------------------------------------------
-- Popups (floating layers)
---------------------------------------------------------------------------
local function popup(name, title, size, command)
  rex.action{
    name = name,
    title = title,
    run = function(ctx)
      local off = (1 - size) / 2
      rex.call("session.new_layer", {
        session_id = ctx.session_id,
        bounds = { off, off, size, size },
        focus = true,
        layout = {
          block = {
            flavor = "com.superlogical.terminal.shell",
            label = title,
            options = {
              command = type(command) == "function" and command(ctx) or command,
              interactive = true,
            },
          },
        },
      })
      return true
    end,
  }
end

-- The ez "rex" plugin (../ez-workspaces-macos/plugins/rex) opens or focuses
-- the picked session as a Rex session; the popup closes when ez exits.
-- A layer's shell doesn't start in the focused pane's directory, and plain
-- `ez` picks the repo from its cwd (else it shows the full -a browser), so
-- cd into the cwd of whatever the focused pane is running first.
local function ez_here(flags)
  return function(ctx)
    return { "zsh", "-ic",
      'd=$("$1" block call -b "$2" process 2>/dev/null | jq -r ".foreground.cwd // .child.cwd // empty")\n'
        .. '[ -n "$d" ] && cd -- "$d"\n'
        .. "ez " .. flags .. "--on-enter rex --on-create rex",
      "zsh", REX_BIN, ctx.block_id or "" }
  end
end
popup("ez_popup", "ez", 0.8, ez_here(""))
popup("ez_all_popup", "ez -a", 0.8, ez_here("-a "))
popup("ez_note_popup", "Note", 0.65, { "zsh", "-ic", "ez session note open" })
bind(P .. "e", "ez_popup")
bind(P .. "shift+e", "ez_all_popup")
bind(P .. "n", "ez_note_popup")

---------------------------------------------------------------------------
-- Copy mode: tmux/emacs-style keys instead of Rex's built-in vim ones.
-- Rex has no copy-mode key table, so alt+c enters copy mode AND an exclusive
-- Rex mode "copy" holding these keys; every exit path leaves both.
---------------------------------------------------------------------------
local function cm(action, args) return { action = action, args = args or {} } end

rex.action{
  name = "copy_mode_start",
  title = "Copy Mode (tmux keys)",
  run = function()
    rex.client.queue("pane.copy_mode.enter", {})
    rex.client.queue("client.mode.enter", { name = "copy" })
    return true
  end,
}

-- Run one copy-mode action, then leave copy mode and the "copy" Rex mode.
local function copy_and_leave(name, title, action)
  rex.action{
    name = name,
    title = title,
    run = function()
      rex.client.queue(action, {})
      rex.client.queue("client.mode.exit", {})
      return true
    end,
  }
end
copy_and_leave("copy_mode_yank", "Copy Selection and Leave Copy Mode", "pane.copy_mode.yank")
copy_and_leave("copy_mode_yank_eol", "Copy to End of Line and Leave Copy Mode", "pane.copy_mode.copy_to_line_end")
copy_and_leave("copy_mode_cancel", "Leave Copy Mode", "pane.copy_mode.exit")

-- Not exclusive: unbound keys fall through to Rex's own copy mode (which
-- already keeps them out of the shell), so typing a search query still works.

local copy_keys = {
  -- leave
  enter = cm("copy_mode_yank"),            -- copy selection
  ["alt+w"] = cm("copy_mode_yank"),        -- tmux emacs copy
  ["cmd+c"] = cm("copy_mode_yank"),
  ["ctrl+k"] = cm("copy_mode_yank_eol"),   -- copy to end of line
  escape = cm("copy_mode_cancel"),
  q = cm("copy_mode_cancel"),
  ["ctrl+g"] = cm("copy_mode_cancel"),     -- tmux emacs cancel

  -- mark (press again to clear)
  space = cm("pane.copy_mode.select", { mode = "char" }),
  ["ctrl+space"] = cm("pane.copy_mode.select", { mode = "char" }),
  ["shift+space"] = cm("pane.copy_mode.select", { mode = "line" }),
  ["alt+space"] = cm("pane.copy_mode.select", { mode = "block" }),  -- rectangle
  ["ctrl+x"] = cm("pane.copy_mode.swap_ends"),

  -- search
  ["ctrl+s"] = cm("pane.copy_mode.search", { direction = "forward" }),
  ["ctrl+r"] = cm("pane.copy_mode.search", { direction = "backward" }),
  f3 = cm("pane.copy_mode.search_again", { direction = "same" }),
  ["shift+f3"] = cm("pane.copy_mode.search_again", { direction = "opposite" }),
}

-- Motions: plain key moves; with shift it also starts/extends a selection.
local motions = {
  left = "left", right = "right", up = "up", down = "down",
  ["ctrl+left"] = "word_backward", ["ctrl+right"] = "word_forward",
  ["alt+left"] = "word_backward", ["alt+right"] = "word_forward",
  ["ctrl+up"] = "paragraph_backward", ["ctrl+down"] = "paragraph_forward",
  home = "line_start", ["end"] = "line_end",
  ["ctrl+a"] = "line_start", ["ctrl+e"] = "line_end",
  pageup = "page_up", pagedown = "page_down",
  ["ctrl+home"] = "history_top", ["ctrl+end"] = "history_bottom",
}
for key, to in pairs(motions) do
  copy_keys[key] = cm("pane.copy_mode.move", { to = to })
  -- shift goes after ctrl/alt: ctrl+shift+left
  local shifted = key:find("+", 1, true) and key:gsub("^(%a+)%+", "%1+shift+") or ("shift+" .. key)
  copy_keys[shifted] = cm("pane.copy_mode.move", { to = to, select = true })
end

for key, b in pairs(copy_keys) do
  rex.bind("copy/" .. key, b.action, b.args)
end

---------------------------------------------------------------------------
-- Edit scrollback in nvim (herdr edit_scrollback, prefix+c)
---------------------------------------------------------------------------
rex.action{
  name = "edit_scrollback",
  title = "Edit Scrollback in nvim",
  run = function(ctx)
    if not ctx.block_id then return true end
    local file = os.tmpname() .. ".txt"
    rex.exec{ "sh", "-c",
      '"$1" capture -s "$2" -b "$3" --trim > "$4"',
      "sh", REX_BIN, ctx.session_id, ctx.block_id, file }
    rex.call("session.new_layer", {
      session_id = ctx.session_id,
      bounds = { 0, 0, 1, 1 },
      focus = true,
      layout = {
        block = {
          flavor = "com.superlogical.terminal.shell",
          label = "scrollback",
          options = { command = { "nvim", "+", file } },
        },
      },
    })
    return true
  end,
}
bind(P .. "c", "edit_scrollback")

---------------------------------------------------------------------------
-- Ghostty parity: custom key sequences from ../ghostty/config(.macos)
-- Rex doesn't read Ghostty's config, so type the same bytes into the pane.
---------------------------------------------------------------------------
local function send_seq(name, key, data)
  rex.action{
    name = name,
    title = "Send " .. key,
    run = function(ctx)
      if ctx.block_id then
        rex.block.call("com.superlogical.terminal", "write",
          { block_id = ctx.block_id, data = data })
      end
      return true
    end,
  }
  bind(key, name)
end

send_seq("seq_shift_enter",    "shift+enter",     "\27[13;2u")
send_seq("seq_ctrl_enter",     "ctrl+enter",      "\27[13;5u")
send_seq("seq_ctrl_tab",       "ctrl+tab",        "\27[27;5;9~")
send_seq("seq_ctrl_shift_tab", "ctrl+shift+tab",  "\27[27;6;9~")
send_seq("seq_ctrl_semicolon", "ctrl+;",          "\27;")
send_seq("seq_ctrl_0",         "ctrl+0",          "\27[48;5u")
send_seq("seq_ctrl_left",      "ctrl+left",       "\27[1;5D")
send_seq("seq_ctrl_right",     "ctrl+right",      "\27[1;5C")
-- Karabiner sends F18 for ctrl+space (outside Rex) and F17 for ctrl+shift+space;
-- in Rex, ctrl+space becomes cmd+shift+p (command palette, see karabiner.json)
send_seq("seq_ctrl_shift_space", "f17",           "\27[27;6;32~")

bind("ctrl+shift+enter", "client.window.fullscreen.toggle")
bind("cmd+f5", "client.font.reset")
bind("cmd+f6", "client.config.reload")
bind("alt+shift+p", "client.palette.toggle") -- physical Cmd+Shift+P (Karabiner swaps Cmd/Option)
bind("cmd+shift+p", "client.palette.toggle")
