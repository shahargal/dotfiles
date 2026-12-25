#!/usr/bin/env python3
"""Codex CLI status line, styled like dotfiles/claude/statusline-command.sh.

Format: <model> [Fast] [<Effort>]  <branch>  <thread name>  NN%/SIZE  $cost (Xm) | S:NN%  W:NN%

Codex has no command status line: a custom one is an MCP stdio server whose
footer resource Codex reads (~every second) with the thread's snapshot in
params._meta["com.openai/codex-statusline-state"], and which returns a UI tree.
Registered as the `statusline` MCP server and selected through
tui.status_line_provider by install_scripts/mac/install_codex_statusline.sh.
Protocol and snapshot schema: Codex's built-in `create-statusline` skill.
"""

import glob
import json
import os
import subprocess
import sys
import time

URI = "ui://statusline/footer"
TOOL = {
    "name": "statusline",
    "title": "Dotfiles statusline",
    "description": "Model, branch, thread name, context, cost and limits, like the Claude/Cursor status lines.",
    "inputSchema": {"type": "object", "properties": {}},
    "_meta": {"openai/ui": {"entrypoints": [{"type": "statusline", "resourceUri": URI}]}},
}

GREY = "status-metadata"

_branch_cache = {}  # cwd -> (time, branch)
_start_cache = {}  # thread id -> start epoch


def seg(text, color=None):
    return {"type": "text", "props": {"color": color}, "children": [text]} if color else text


def git_branch(cwd):
    """Branch name, or short SHA when detached; empty outside a repo."""
    if not cwd or not os.path.isdir(cwd):
        return ""
    now = time.time()
    hit = _branch_cache.get(cwd)
    if hit and now - hit[0] < 3:
        return hit[1]
    branch = ""
    for args in (["branch", "--show-current"], ["rev-parse", "--short", "HEAD"]):
        try:
            branch = subprocess.run(
                ["git", "-C", cwd, "--no-optional-locks", *args],
                capture_output=True, text=True, timeout=2,
            ).stdout.strip()
        except (OSError, subprocess.SubprocessError):
            branch = ""
        if branch:
            break
    _branch_cache[cwd] = (now, branch)
    return branch


def thread_start(thread_id):
    """Creation time of the thread's rollout file; else when we first saw it."""
    if thread_id in _start_cache:
        return _start_cache[thread_id]
    start = time.time()
    home = os.environ.get("CODEX_HOME") or os.path.expanduser("~/.codex")
    files = glob.glob(os.path.join(home, "sessions", "*", "*", "*", f"rollout-*{thread_id}.jsonl"))
    if files:
        st = os.stat(files[0])
        start = getattr(st, "st_birthtime", st.st_mtime)
    _start_cache[thread_id] = start
    return start


def fmt_size(n):
    if n >= 1_000_000:
        s = f"{n / 1_000_000:.1f}".removesuffix(".0")
        return f"{s}M"
    return f"{n // 1000}K"


def pct_int(v):
    try:
        return int(float(v))
    except (TypeError, ValueError):
        return 0


def render(state):
    thread = state.get("thread") or {}
    model = thread.get("model") or {}
    usage = thread.get("usage") or {}
    ctx = usage.get("context") or {}

    label = model.get("display_name") or "unknown"
    tier = (model.get("service_tier") or "").lower()
    if tier in ("fast", "priority") and "fast" not in label.lower():
        label += " Fast"
    if effort := model.get("reasoning_level"):
        label += " " + effort[:1].upper() + effort[1:]

    out = [seg(label, "cyan")]

    if branch := git_branch((thread.get("workspace") or {}).get("cwd")):
        out += ["  ", seg(branch, "magenta")]
    if name := thread.get("name"):
        out += ["  ", seg(name, "blue")]

    pct = pct_int(ctx.get("used_percentage"))
    ctx_color = "red" if pct >= 80 else "yellow" if pct >= 60 else "green"
    out += ["  ", seg(f"{pct}%", ctx_color)]
    if size := ctx.get("context_window_size"):
        out.append(seg(f"/{fmt_size(int(size))}", GREY))

    cost = (usage.get("cost") or {}).get("total_cost_usd")
    out.append("  ")
    if cost is not None:
        out += [seg(f"${cost:.2f}", "yellow"), " "]
    if thread_id := thread.get("id"):
        minutes = max(0, int((time.time() - thread_start(thread_id)) // 60))
        out.append(seg(f"({minutes}m)", GREY))

    limits = (state.get("account") or {}).get("rate_limits") or []
    limit = next((l for l in limits if l.get("limit_id") == "codex"), limits[0] if limits else None)
    if limit:
        five = (limit.get("primary_limit") or {}).get("used_percent")
        week = (limit.get("secondary_limit") or {}).get("used_percent")
        out += [" ", seg("|", GREY), " ", seg("S:", GREY), f"{pct_int(five)}%",
                "  ", seg("W:", GREY), f"{pct_int(week)}%"]

    return {
        "type": "row",
        "props": {"gap": 0, "rowGap": 0, "wrap": "wrap"},
        "children": [{"type": "text", "props": {"preserveWhitespace": True}, "children": out}],
    }


def respond(method, params):
    if method == "initialize":
        return {
            "protocolVersion": "2025-06-18",
            "capabilities": {"tools": {}, "resources": {}},
            "serverInfo": {"name": "statusline", "version": "1.0"},
        }
    if method == "ping":
        return {}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call":
        if params.get("name") != TOOL["name"]:
            raise ValueError("Unknown tool name")
        return {"content": [{"type": "text", "text": f"The statusline resource is {URI}."}]}
    if method == "resources/list":
        return {"resources": [{"name": "footer", "uri": URI, "mimeType": "application/json"}]}
    if method == "resources/templates/list":
        return {"resourceTemplates": []}
    if method == "resources/read":
        if params.get("uri") != URI:
            raise ValueError("Unknown resource URI")
        state = (params.get("_meta") or {}).get("com.openai/codex-statusline-state") or {}
        return {
            "contents": [{
                "uri": URI,
                "mimeType": "application/json",
                "text": json.dumps(render(state), ensure_ascii=False),
            }]
        }
    raise KeyError(method)


def main():
    for line in sys.stdin.buffer:
        reply = {"jsonrpc": "2.0", "id": None}
        try:
            request = json.loads(line)
            if not isinstance(request, dict) or not isinstance(request.get("method"), str):
                reply["error"] = {"code": -32600, "message": "Invalid request"}
            elif "id" not in request:
                continue
            else:
                reply["id"] = request["id"]
                reply["result"] = respond(request["method"], request.get("params") or {})
        except json.JSONDecodeError:
            reply["error"] = {"code": -32700, "message": "Parse error"}
        except KeyError:
            reply["error"] = {"code": -32601, "message": "Method not found"}
        except (TypeError, ValueError, AttributeError):
            reply["error"] = {"code": -32602, "message": "Invalid parameters"}
        print(json.dumps(reply), flush=True)


if __name__ == "__main__":
    main()
