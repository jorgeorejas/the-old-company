"""MCP server (stdio, no dependencies) to drive a private headless Factorio.

Registered for Claude Code in the repo's .mcp.json. Every tool works on the
test server of tools/factorio/server.py: its own write-data folder, never the
player's saves or settings.
"""
import contextlib
import io
import json
import sys
import traceback

from . import e2e_act1
from .server import Factorio, FactorioError

PROTOCOL = "2025-06-18"

TOOLS = [
    {"name": "factorio_start",
     "description": "Start the private headless Factorio. scenario: 'debug' (act-1-debug, in the test-only mod; default), 'act1' "
                    "(the-old-company), 'signals' (test-only signal yard) or 'mod/name'; or save: path to a .zip. Stops any test server first "
                    "if restart is true. Returns tick, ruin states and radio counts.",
     "inputSchema": {"type": "object", "properties": {
         "scenario": {"type": "string"}, "save": {"type": "string"}, "restart": {"type": "boolean"}}}},
    {"name": "factorio_stop", "description": "Stop the private headless Factorio.",
     "inputSchema": {"type": "object", "properties": {}}},
    {"name": "factorio_lua",
     "description": "Run Lua on the server and return what it printed with rcon.print. A code starting with '=' "
                    "is an expression whose value is printed (serpent). mod_context true (default) runs inside "
                    "the mod, with its storage (storage.ruins, storage.radio...); false runs in the scenario. "
                    "The surface is game.surfaces['toc-valley'].",
     "inputSchema": {"type": "object", "required": ["code"], "properties": {
         "code": {"type": "string"}, "mod_context": {"type": "boolean"}}}},
    {"name": "factorio_run_ticks",
     "description": "Advance the game exactly n ticks (60 = 1 s) as fast as possible, then leave it paused.",
     "inputSchema": {"type": "object", "required": ["n"], "properties": {"n": {"type": "integer"}}}},
    {"name": "factorio_status", "description": "Tick, speed, paused, ruin states, radio sent and queued.",
     "inputSchema": {"type": "object", "properties": {}}},
    {"name": "factorio_save", "description": "Save the game to the private saves folder; returns the path.",
     "inputSchema": {"type": "object", "required": ["name"], "properties": {"name": {"type": "string"}}}},
    {"name": "factorio_log",
     "description": "Last lines of the server output and factorio-current.log, optionally filtered by a regex.",
     "inputSchema": {"type": "object", "properties": {"lines": {"type": "integer"}, "grep": {"type": "string"}}}},
    {"name": "factorio_e2e_act1",
     "description": "Run the Act I end-to-end test (starts and stops its own server; about 30-150 s). "
                    "Returns the pass/fail table.",
     "inputSchema": {"type": "object", "properties": {}}},
    {"name": "factorio_screenshots",
     "description": "Pictures of the game, drawn without any window from the game's own sprites and what the "
                    "test server reports (starts a debug server if none is running). style 'map' draws the map "
                    "view instead (good for big areas). client=true (or gui, or the 'radio' shot) uses a real "
                    "Factorio client that joins the server instead (opens a muted window; refuses while the "
                    "player's own Factorio is open). With no shots and no targets: the whole Act I set (capsule "
                    "and each ruin before, /toc-wake all, each ruin after; radio only with the client) plus a "
                    "contact sheet. shots: names from that set "
                    "(e.g. 'washery-before', 'incline-after', 'radio'). targets: 'NAME=X,Y[@ZOOM]'. setup: Lua "
                    "run in the mod before the shots. gui: include the GUI in target shots. Returns the 960 px "
                    "PNG paths under art/screens/<branch>/ (to commit and embed in a PR) and the full-size folder.",
     "inputSchema": {"type": "object", "properties": {
         "shots": {"type": "array", "items": {"type": "string"}},
         "targets": {"type": "array", "items": {"type": "string"}},
         "setup": {"type": "string"}, "gui": {"type": "boolean"}, "branch": {"type": "string"},
         "save": {"type": "string"}, "client": {"type": "boolean"},
         "style": {"type": "string", "enum": ["sprites", "map"]}}}},
]


def call(name, a):
    if name == "factorio_start":
        if a.get("restart"):
            running = Factorio.running()
            if running:
                running.stop()
        f = Factorio.start(scenario=a.get("scenario") or "debug", save=a.get("save"))
        return json.dumps(f.status(), indent=1)
    if name == "factorio_stop":
        f = Factorio.running()
        if not f:
            return "not running"
        f.stop()
        return "stopped"
    if name == "factorio_lua":
        return Factorio.get().lua(a["code"], mod=a.get("mod_context", True)) or "(no output)"
    if name == "factorio_run_ticks":
        return f"tick {Factorio.get().run_ticks(int(a['n']))}"
    if name == "factorio_status":
        return json.dumps(Factorio.get().status(), indent=1)
    if name == "factorio_save":
        path, out = Factorio.get().save(a["name"])
        return f"{path}\n{out}".strip()
    if name == "factorio_log":
        f = Factorio.running() or Factorio({"source": "", "pid": 0})
        return f.tail(int(a.get("lines") or 50), a.get("grep")) or "(empty)"
    if name == "factorio_e2e_act1":
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            code = e2e_act1.main([])
        return buf.getvalue() + f"\nexit {code}"
    if name == "factorio_screenshots":
        from . import screens
        return json.dumps(screens.run(names=a.get("shots") or [], targets=a.get("targets") or [],
                                      setup=a.get("setup"), gui=bool(a.get("gui")), out_branch=a.get("branch"),
                                      save=a.get("save"), client=bool(a.get("client")),
                                      style=a.get("style") or "sprites"), indent=1)
    raise FactorioError(f"unknown tool {name}")


def reply(rid, result=None, error=None):
    msg = {"jsonrpc": "2.0", "id": rid}
    if error:
        msg["error"] = error
    else:
        msg["result"] = result
    sys.stdout.write(json.dumps(msg) + "\n")
    sys.stdout.flush()


def handle(msg):
    method, rid, params = msg.get("method"), msg.get("id"), msg.get("params") or {}
    if rid is None:  # notification
        return
    if method == "initialize":
        reply(rid, {"protocolVersion": params.get("protocolVersion", PROTOCOL),
                    "capabilities": {"tools": {}},
                    "serverInfo": {"name": "factorio", "version": "0.1.0"}})
    elif method == "ping":
        reply(rid, {})
    elif method == "tools/list":
        reply(rid, {"tools": TOOLS})
    elif method == "tools/call":
        try:
            text = call(params["name"], params.get("arguments") or {})
            reply(rid, {"content": [{"type": "text", "text": text}], "isError": False})
        except FactorioError as e:
            reply(rid, {"content": [{"type": "text", "text": str(e)}], "isError": True})
        except Exception:
            reply(rid, {"content": [{"type": "text", "text": traceback.format_exc()}], "isError": True})
    else:
        reply(rid, error={"code": -32601, "message": f"method not found: {method}"})


def main():
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            msg = json.loads(line)
        except ValueError:
            reply(None, error={"code": -32700, "message": "parse error"})
            continue
        handle(msg)


if __name__ == "__main__":
    main()
