"""The packaged mod, installed clean: the zip from tools/package.py and nothing else.

A player who downloads The Old Company from the portal gets one zip in their mods folder. This
checks that zip on its own, in a fresh write-data folder (never the player's Factorio folder and
never .factorio-test), with no repo symlinks and no test mod:

1. the zip: named {mod}_{version}.zip, one top folder, info.json, the MIT LICENSE and the one
   player scenario with a real map (blueprint.zip, not a link), nothing from the repo that is not for the game;
2. with Space Age, quality and elevated rails (as the game ships them): the scenario
   "the-old-company/the-old-company" starts headless (as tools/factorio/server.py starts one), the
   Valley is built, the radio starts, ~600 ticks run, and no Lua error is in the log;
3. the same with only base and the mod;
4. Freeplay with the zip: with a player (`--test-scenario base/freeplay`), a test-only probe mod
   (tools/factorio/test-mod/the-old-company-probe) sees that the mod added nothing to the world:
   no surface, no window, no drawing, no entity, no technology. Then a server with the zip alone
   starts Freeplay and RCON looks inside the mod: nothing in its storage, no commands, and only the
   handler for a new player (the chat line). A mod cannot read another's chat, and a test-scenario
   game does not save, so that the line is said once per player is test/gate_freeplay_test.lua's.

    python3 -m tools.factorio.e2e_package                 # builds the zip first
    python3 -m tools.factorio.e2e_package --no-build      # test dist/ as it is
    python3 -m tools.factorio.e2e_package --dir PATH      # where the fresh folders go
                                                          # (default $TOC_PKG_TMP or <tmp>/ft-pkg)
"""
import json
import os
import re
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path

from . import server
from .server import MOD_NAME, TEST_MOD_NAME, Factorio, FactorioError, binary

REPO = server.REPO
PROBE = "the-old-company-probe"
PROBE_DIR = REPO / "tools" / "factorio" / "test-mod" / PROBE
BUILTIN = ["base", "elevated-rails", "quality", "recycler", "space-age"]
SCENARIO = f"{MOD_NAME}/{MOD_NAME}"
TICKS = 600
ERRORS = r"(Error|error while running|__the-old-company__/.*:\d+:)"


def build_zip(build=True):
    sys.path.insert(0, str(REPO / "tools"))
    import package  # tools/package.py
    if build:
        return package.build()
    ver = package.version()
    return package.DIST / f"{MOD_NAME}_{ver}.zip"


def fresh(base, name, zip_path, mods_on, extra=()):
    """A new write-data folder with only the zip (and any extra mod folder copied in) in mods/."""
    root = Path(tempfile.mkdtemp(prefix=name + "-", dir=base))
    (root / "data" / "saves").mkdir(parents=True)
    mods = root / "mods"
    mods.mkdir()
    shutil.copy2(zip_path, mods / zip_path.name)
    for src in extra:
        shutil.copytree(src, mods / Path(src).name)
    on = list(mods_on) + [MOD_NAME] + [Path(s).name for s in extra]
    (mods / "mod-list.json").write_text(json.dumps({"mods": [{"name": m, "enabled": m in on} for m in BUILTIN]
                                                    + [{"name": m, "enabled": True} for m in on if m not in BUILTIN]},
                                                   indent=1))
    (root / "config.ini").write_text(f"[path]\nwrite-data={root / 'data'}\n")
    (root / "server-settings.json").write_text(json.dumps({
        "name": "toc-package", "description": "", "visibility": {"public": False, "lan": False},
        "require_user_verification": False, "auto_pause": False, "autosave_interval": 0,
        "autosave_only_on_server": True, "non_blocking_saving": False}))
    return root


def _port(kind):
    with socket.socket(socket.AF_INET, kind) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def start(root, scenario=None, save=None, timeout=300):
    """A headless server in root, from a scenario or a save, as server.Factorio.start does it, but with
    root's own mods folder (no repo symlinks)."""
    os.environ["TOC_FACTORIO_DATA"] = str(root)  # Factorio.tail/errors read root/data/factorio-current.log
    port, rport = _port(socket.SOCK_DGRAM), _port(socket.SOCK_STREAM)
    password = secrets.token_hex(12)
    log = root / "server.out"
    args = [str(binary()), "--config", str(root / "config.ini"), "--mod-directory", str(root / "mods"),
            "--server-settings", str(root / "server-settings.json"), "--port", str(port),
            "--rcon-bind", f"127.0.0.1:{rport}", "--rcon-password", password, "--disable-audio"]
    args += ["--start-server", str(save)] if save else ["--start-server-load-scenario", scenario]
    with open(log, "w") as out:
        proc = subprocess.Popen(["/bin/sh", "-c", "tail -f /dev/null | exec \"$0\" \"$@\""] + args, stdout=out,
                                stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True)
    f = Factorio({"pid": proc.pid, "pgid": os.getpgid(proc.pid), "rcon_port": rport, "password": password,
                  "source": str(save or scenario), "started": time.time(), "log": str(log)})
    deadline = time.time() + timeout
    while time.time() < deadline:
        if proc.poll() is not None:
            raise FactorioError("Factorio exited while starting:\n" + f.tail(30))
        if "changing state from(CreatingGame) to(InGame)" in log.read_text(errors="replace"):
            break
        time.sleep(0.5)
    else:
        f.stop()
        raise FactorioError("Factorio did not reach InGame in time:\n" + f.tail(30))
    while time.time() < deadline:
        try:
            f.rcon()
            break
        except OSError:
            time.sleep(0.5)
    f.lua("game.speed = 1")
    return f


def stop(f):
    try:
        f.stop()
    except Exception:
        try:
            os.killpg(f.state["pgid"], signal.SIGKILL)
        except OSError:
            pass


def lua_errors(text):
    return [l for l in text.splitlines() if re.search(ERRORS, l) and "[toc signals]" not in l]


def check_zip(zip_path, row):
    ver = json.loads((server.MOD_DIR / "info.json").read_text())["version"]
    with zipfile.ZipFile(zip_path) as z:
        names = z.namelist()
        tops = {n.split("/")[0] for n in names}
        top = next(iter(tops))
        info = json.loads(z.read(f"{top}/info.json"))
        lic = z.read(f"{top}/LICENSE").decode() if f"{top}/LICENSE" in names else ""
        scen = sorted({n.split("/")[2] for n in names if n.startswith(f"{top}/scenarios/") and n.count("/") >= 3
                       and n.split("/")[2]})
        bp = z.getinfo(f"{top}/scenarios/{MOD_NAME}/blueprint.zip")
        bp_is_link = (bp.external_attr >> 16) & 0o170000 == 0o120000
        inner_ok = zipfile.is_zipfile(z.open(bp.filename)) if not bp_is_link else False
        dev = [n for n in names if re.search(r"(\.DS_Store|\.py$|\.md$|_test\.lua$|node_modules|act-1-debug|/test/|/docs/)", n)]
    row("zip named {mod}_{version}.zip", zip_path.name == f"{MOD_NAME}_{ver}.zip", zip_path.name)
    row("one top folder", len(tops) == 1 and top == f"{MOD_NAME}_{ver}", ", ".join(sorted(tops)))
    row("info.json in the zip", info.get("name") == MOD_NAME and info.get("version") == ver,
        f"{info.get('name')} {info.get('version')}, factorio {info.get('factorio_version')}")
    row("LICENSE in the zip (MIT)", lic.startswith("MIT License") and "Jorge Orejas" in lic,
        f"{len(lic)} chars" if lic else "missing")
    row("one scenario, the player's", scen == [MOD_NAME], ", ".join(scen))
    row("the map is a real file", not bp_is_link and inner_ok and bp.file_size > 1_000_000,
        f"blueprint.zip {bp.file_size} bytes, a zip: {inner_ok}")
    row("no dev files", not dev, ", ".join(dev[:8]) or f"{len(names)} entries")


def scenario_run(base, zip_path, label, mods_on, expect_sa, row):
    root = fresh(base, label, zip_path, mods_on)
    present = sorted(p.name for p in (root / "mods").iterdir())
    row(f"{label}: only the zip in mods/", present == sorted([zip_path.name, "mod-list.json"]), ", ".join(present))
    f = None
    try:
        f = start(root, scenario=SCENARIO)
        log = (root / "server.out").read_text(errors="replace")
        loaded = re.findall(r"Loading mod (\S+) (\S+) \(control\.lua\)|Loading mod (\S+) (\S+) \(data\.lua\)", log)
        names = sorted({a or c for a, b, c, d in loaded})
        row(f"{label}: mods loaded", MOD_NAME in names and TEST_MOD_NAME not in names and PROBE not in names
            and (("space-age" in names) == expect_sa), " ".join(names))
        active = json.loads(f.lua("rcon.print(helpers.table_to_json(script.active_mods))"))
        row(f"{label}: the mod is the zip's version, no test mod", active.get(MOD_NAME) == json.loads(
            (server.MOD_DIR / "info.json").read_text())["version"] and TEST_MOD_NAME not in active,
            ", ".join(f"{k} {v}" for k, v in sorted(active.items())))
        lvl = f.lua("rcon.print(script.level.mod_name .. '/' .. script.level.level_name)", mod=True)
        row(f"{label}: the player's scenario", lvl.strip() == SCENARIO, lvl.strip())
        f.run_ticks(TICKS, timeout=300)
        st = json.loads(f.lua(
            "local n, a = 0, 0 for _, r in pairs(storage.ruins or {}) do n = n + 1 end "
            "rcon.print(helpers.table_to_json({tick = game.tick, valley = game.surfaces['toc-valley'] ~= nil, "
            "ruins = n, asleep = (function() local k = 0 for _, r in pairs(storage.ruins or {}) do "
            "if r.state ~= 'awake' then k = k + 1 end end return k end)(), "
            "peaceful = game.surfaces['toc-valley'] and game.surfaces['toc-valley'].peaceful_mode or false, "
            "debug_cmd = commands.commands['toc-wake'] ~= nil}))", mod=True))
        row(f"{label}: the Valley is built and runs", st["valley"] and st["ruins"] > 0 and st["asleep"] == st["ruins"]
            and st["tick"] >= TICKS and st["peaceful"] and not st["debug_cmd"],
            f"tick {st['tick']}, {st['ruins']} ruins ({st['asleep']} asleep), peaceful {st['peaceful']}, "
            f"/toc-wake {'there' if st['debug_cmd'] else 'absent'}")
        errs = lua_errors(f.tail(100000))
        row(f"{label}: no Lua errors in the log", not errs, "\n".join(errs[-5:])[:500] or "none")
    except FactorioError as e:
        row(f"{label}: run", False, str(e)[:500])
    finally:
        if f:
            stop(f)
    return root


def freeplay_run(base, zip_path, row):
    root = fresh(base, "freeplay", zip_path, BUILTIN, extra=[PROBE_DIR])
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    with open(root / "test.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(root / "config.ini"), "--mod-directory", str(root / "mods"),
                            "--disable-audio", "--test-scenario", "base/freeplay", "--test-ticks", "300"],
                           stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, timeout=600)
    text = (root / "test.out").read_text(errors="replace")
    out = root / "data" / "script-output" / "toc-probe" / "freeplay.json"
    if not out.exists():
        row("freeplay: the probe ran", False, f"exit {r.returncode}; " + "\n".join(text.splitlines()[-15:]))
        return root
    o = json.loads(out.read_text())
    row("freeplay: a player in a Freeplay game with the zip", o["level"] == "freeplay" and o["players"] == 1
        and MOD_NAME in o["mods"], f"level {o['level']}, {o['players']} player, tick {o['tick']}")
    toc_surfaces = [s for s in o["surfaces"] if s.startswith("toc")]
    row("freeplay: the world is not touched", not toc_surfaces and not o["gui"] and o["drawings"] == 0
        and o["entities"] == 0 and not o["techs"],
        f"surfaces {o['surfaces']}, mod windows {o['gui']}, drawings {o['drawings']}, toc- entities "
        f"{o['entities']}, toc- technologies {o['techs']}")
    errs = lua_errors(text)
    row("freeplay: no Lua errors", not errs and r.returncode == 0, "\n".join(errs[-5:])[:400] or f"exit {r.returncode}")
    # the probe cannot read the chat, and a test-scenario game does not save: a server with the zip alone
    # starts Freeplay and RCON looks inside the mod
    srv = fresh(base, "freeplay-server", zip_path, BUILTIN)
    f = None
    try:
        f = start(srv, scenario="base/freeplay")
        f.run_ticks(300, timeout=120)
        st = json.loads(f.lua(
            "local keys = {} for k in pairs(storage) do keys[#keys + 1] = k end table.sort(keys) "
            "local h = function(e) return script.get_event_handler(defines.events[e]) ~= nil end "
            "rcon.print(helpers.table_to_json({keys = keys, created = h('on_player_created'), tick = h('on_tick'), "
            "built = h('on_built_entity'), gui = h('on_gui_click'), chunk = h('on_chunk_generated'), "
            
            "commands = (function() local n = 0 for k in pairs(commands.commands) do if k:sub(1, 4) == 'toc-' then n = n + 1 end end return n end)()}))",
            mod=True))
        quiet = not st["keys"] and st["created"] and not (st["tick"] or st["built"] or st["gui"] or st["chunk"]) \
            and st["commands"] == 0
        row("freeplay: only the chat-line handler, nothing kept", quiet,
            f"storage keys {st['keys'] or 'none'}; on_player_created {st['created']}, on_tick {st['tick']}, "
            f"on_built_entity {st['built']}, on_gui_click {st['gui']}, on_chunk_generated {st['chunk']}, "
            f"toc- commands {st['commands']} (the line itself, once per player: test/gate_freeplay_test.lua)")
        errs = lua_errors(f.tail(100000))
        row("freeplay server: no Lua errors", not errs, "\n".join(errs[-5:])[:400] or "none")
    except FactorioError as e:
        row("freeplay server: run", False, str(e)[:400])
    finally:
        if f:
            stop(f)
    shutil.rmtree(srv, ignore_errors=True)
    return root


def main(argv):
    base = Path(os.environ.get("TOC_PKG_TMP", Path(tempfile.gettempdir()) / "ft-pkg"))
    if "--dir" in argv:
        base = Path(argv[argv.index("--dir") + 1])
    base.mkdir(parents=True, exist_ok=True)
    if Factorio.running():
        print("note: a test server is running in .factorio-test; this one runs next to it")
    t0 = time.time()
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    zip_path = build_zip("--no-build" not in argv)
    check_zip(zip_path, row)
    roots = [scenario_run(base, zip_path, "space-age", BUILTIN, True, row),
             scenario_run(base, zip_path, "vanilla", ["base"], False, row),
             freeplay_run(base, zip_path, row)]

    w = max(len(r[0]) for r in rows)
    print(f"\nThe packaged mod, installed clean ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    if not failed and "--keep" not in argv:
        for r in roots:
            shutil.rmtree(r, ignore_errors=True)
    else:
        print("folders kept: " + ", ".join(str(r) for r in roots))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
