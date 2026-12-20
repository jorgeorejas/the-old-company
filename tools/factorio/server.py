"""Run a private headless Factorio for testing The Old Company.

Everything lives in its own write-data folder (default: <repo>/.factorio-test,
or $TOC_FACTORIO_DATA), so it never touches the player's own saves, settings or
mods, and it can run while the player has Factorio open. The mod is loaded from
the repo through a symlink.
"""
import filecmp
import json
import os
import re
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import time
from pathlib import Path

from .rcon import Rcon, RconError

REPO = Path(__file__).resolve().parents[2]
MOD_NAME = "the-old-company"
MOD_DIR = REPO / "mod" / MOD_NAME
# Test scenarios (act-1-debug with its kit and commands, and the ones only the automatic tests
# use) live in a test-only mod, loaded here and never in the player's own mods folder, so a
# player's New game shows only the real scenario (since 0.15.0).
TEST_MOD_NAME = f"{MOD_NAME}-tests"
TEST_MOD_DIR = REPO / "tools" / "factorio" / "test-mod" / TEST_MOD_NAME
DEFAULT_BIN = Path.home() / "Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/MacOS/factorio"
MODS_ON = ["base", "elevated-rails", "quality", "space-age", "recycler", MOD_NAME, TEST_MOD_NAME]
SCENARIOS = {"debug": f"{TEST_MOD_NAME}/act-1-debug", "act1": f"{MOD_NAME}/{MOD_NAME}",
             "signals": f"{TEST_MOD_NAME}/signal-ruins"}


def scenario_source(scenario):
    """What Factorio loads for a scenario name. 'debug' is act-1-debug: in the test mod since 0.15.0,
    in the mod itself before (an old version under test, e2e_migrate, still has it there)."""
    if scenario == "debug" and not (Path(TEST_MOD_DIR) / "scenarios" / "act-1-debug").is_dir():
        return f"{MOD_NAME}/act-1-debug"
    return SCENARIOS.get(scenario, scenario)


class FactorioError(Exception):
    pass


# The Valley map (tools/factorio/bake.py) is tracked once, in the real scenario. Factorio reads a
# scenario's map only from its own folder, so the other scenarios that play in the Valley get theirs
# here, before any test (untracked: *.zip in .gitignore):
#   * act-1-debug, player-test, playthrough, playthrough-villages, blind-play, in the test mod
#     (never zipped): a symlink;
#   * act-1-debug in the mod itself, only in versions before 0.15.0 (e2e_migrate): a real copy, as
#     those versions had it, so their mod zip had a real file.
MAP_SOURCE = ("scenarios", MOD_NAME, "blueprint.zip")
MAP_COPIES = [("scenarios", "act-1-debug")]
MAP_LINKS = [("scenarios", s) for s in ("act-1-debug", "player-test", "playthrough", "playthrough-villages",
                                        "blind-play")]


def place_maps(mod_dir=None, test_mod_dir=None):
    """Put the Valley map into every scenario that plays in the Valley; returns what changed.
    Defaults to MOD_DIR and TEST_MOD_DIR at call time (e2e_migrate points them at an old version)."""
    mod_dir = Path(mod_dir or MOD_DIR)
    test_mod_dir = Path(test_mod_dir or TEST_MOD_DIR)
    src = mod_dir.joinpath(*MAP_SOURCE)
    if not src.is_file():  # only bake.py can start without it (its scenario makes the ground)
        print(f"warning: no Valley map at {src} (python3 -m tools.factorio.bake makes it)", file=sys.stderr)
        return []
    done = []
    for parts in MAP_COPIES:
        folder = mod_dir.joinpath(*parts)
        if not folder.is_dir():
            continue  # since 0.15.0 act-1-debug is in the test mod
        if not (folder / "control.lua").is_file():
            # A checkout updated across 0.15.0 keeps the untracked map copy (ignored, so git leaves it)
            # in an otherwise empty act-1-debug, and Factorio would list that folder as a second,
            # nameless scenario. Take the leftover away; never a folder with anything else in it.
            if all(f.name == "blueprint.zip" or f.name.startswith(".blueprint-") for f in folder.iterdir()):
                shutil.rmtree(folder)
                done.append(folder)
            continue
        dst = mod_dir.joinpath(*parts, "blueprint.zip")
        if dst.is_symlink():
            dst.unlink()
        if not (dst.is_file() and filecmp.cmp(src, dst, shallow=True)):
            tmp = dst.with_name(f".blueprint-{os.getpid()}.zip")
            shutil.copy2(src, tmp)
            os.replace(tmp, dst)  # a Factorio reading the old copy, or another test placing it, never sees half a file
            done.append(dst)
    for parts in MAP_LINKS:
        folder = test_mod_dir.joinpath(*parts)
        if not folder.is_dir():
            continue  # an old test mod (e2e_migrate) may not have every scenario
        dst = folder / "blueprint.zip"
        if dst.is_symlink() and dst.resolve() == src.resolve():
            continue
        if dst.is_file() and not dst.is_symlink() and filecmp.cmp(src, dst, shallow=False):
            continue  # an old version's own tracked copy
        tmp = folder / f".blueprint-{os.getpid()}.zip"
        if tmp.is_symlink() or tmp.exists():
            tmp.unlink()
        tmp.symlink_to(os.path.relpath(src, folder))
        os.replace(tmp, dst)  # atomic: two tests starting at once can't both unlink and then clash
        done.append(dst)
    return done


def data_dir():
    return Path(os.environ.get("TOC_FACTORIO_DATA", REPO / ".factorio-test")).resolve()


def binary():
    b = Path(os.environ.get("FACTORIO_BIN", DEFAULT_BIN))
    if not b.exists():
        raise FactorioError(f"Factorio binary not found at {b} (set FACTORIO_BIN)")
    return b


def _free_port(kind):
    with socket.socket(socket.AF_INET, kind) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def _prepare(d, extra_mods=(), mods_on=None):
    """Write config, mod list and server settings into the private folder.
    extra_mods: (name, folder) of test-only mods one tool needs, e.g. the lettering reference.
    mods_on: the mods to enable instead of MODS_ON (e2e_perf: vanilla, without Space Age)."""
    # saves/ too: /server-save fails on a fresh folder without it
    (d / "data" / "saves").mkdir(parents=True, exist_ok=True)
    place_maps()
    mods = d / "mods"
    mods.mkdir(exist_ok=True)
    extra_mods = [(n, Path(p).resolve()) for n, p in extra_mods]
    for name, src in [(MOD_NAME, MOD_DIR), (TEST_MOD_NAME, TEST_MOD_DIR)] + extra_mods:
        link = mods / name
        if link.is_symlink() or link.exists():
            if link.resolve() != src:
                link.unlink()
        if not link.exists():
            link.symlink_to(src)
    on = (MODS_ON if mods_on is None else list(mods_on)) + [n for n, _ in extra_mods]
    # a mod in the folder (or a built-in one) left out of the list would load: list it as off
    off = [m for m in MODS_ON if m not in on]
    (mods / "mod-list.json").write_text(json.dumps(
        {"mods": [{"name": m, "enabled": True} for m in on] + [{"name": m, "enabled": False} for m in off]},
        indent=1))
    (d / "config.ini").write_text(f"[path]\nwrite-data={d / 'data'}\n")
    (d / "server-settings.json").write_text(json.dumps({
        "name": "toc-test", "description": "", "visibility": {"public": False, "lan": False},
        "require_user_verification": False, "auto_pause": False, "autosave_interval": 0,
        "autosave_only_on_server": True, "non_blocking_saving": False, "only_admins_can_pause_the_game": False,
    }))


def _state_file():
    return data_dir() / "server.json"


def _alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


class Factorio:
    """A handle on the private headless server (started here or found running)."""

    def __init__(self, state):
        self.state = state
        self._rcon = None

    # -- lifecycle -------------------------------------------------------
    @classmethod
    def start(cls, scenario="debug", save=None, timeout=120, extra_mods=(), mods_on=None):
        """Start a server from a scenario ('debug', 'act1' or 'mod/name') or a save file."""
        running = cls.running()
        if running:
            raise FactorioError(f"a test server is already running (pid {running.state['pid']}); stop it first")
        d = data_dir()
        source = None if save else scenario_source(scenario)
        if source and source.startswith(TEST_MOD_NAME + "/") and mods_on is not None and TEST_MOD_NAME not in mods_on:
            # a test scenario (act-1-debug) with a mod list of its own (e2e_vanilla, e2e_perf): its mod too
            mods_on = list(mods_on) + [TEST_MOD_NAME]
        _prepare(d, extra_mods, mods_on)
        port, rport = _free_port(socket.SOCK_DGRAM), _free_port(socket.SOCK_STREAM)
        password = secrets.token_hex(12)
        log = d / "server.out"
        args = [str(binary()), "--config", str(d / "config.ini"), "--mod-directory", str(d / "mods"),
                "--server-settings", str(d / "server-settings.json"), "--port", str(port),
                "--rcon-bind", f"127.0.0.1:{rport}", "--rcon-password", password]
        if save:
            args += ["--start-server", str(Path(save).resolve())]
            source = str(save)
        else:
            args += ["--start-server-load-scenario", source]
        # A headless server quits when stdin closes, so feed it a pipe that never ends.
        cmd = "tail -f /dev/null | exec \"$0\" \"$@\""
        with open(log, "w") as out:
            proc = subprocess.Popen(["/bin/sh", "-c", cmd] + args, stdout=out, stderr=subprocess.STDOUT,
                                    stdin=subprocess.DEVNULL, start_new_session=True)
        state = {"pid": proc.pid, "pgid": os.getpgid(proc.pid), "rcon_port": rport, "password": password,
                 "source": source, "started": time.time(), "log": str(log)}
        _state_file().write_text(json.dumps(state))
        f = cls(state)
        deadline = time.time() + timeout
        while time.time() < deadline:
            if not _alive(proc.pid):
                raise FactorioError("Factorio exited while starting:\n" + f.tail(30))
            text = log.read_text(errors="replace")
            if "changing state from(CreatingGame) to(InGame)" in text:
                break
            time.sleep(0.5)
        else:
            f.stop()
            raise FactorioError("Factorio did not reach InGame in time:\n" + f.tail(30))
        # RCON comes up right after the game starts
        while time.time() < deadline:
            try:
                f.rcon()
                break
            except (OSError, RconError):
                time.sleep(0.5)
        f.lua("game.speed = 1")
        return f

    @classmethod
    def running(cls):
        sf = _state_file()
        if not sf.exists():
            return None
        state = json.loads(sf.read_text())
        if not _alive(state["pid"]):
            sf.unlink()
            return None
        return cls(state)

    @classmethod
    def get(cls):
        f = cls.running()
        if not f:
            raise FactorioError("no test server running: start one first")
        return f

    def stop(self):
        if self._rcon:
            self._rcon.close()
            self._rcon = None
        try:
            os.killpg(self.state["pgid"], signal.SIGTERM)
        except OSError:
            pass
        for _ in range(40):
            if not _alive(self.state["pid"]):
                break
            time.sleep(0.25)
        else:
            try:
                os.killpg(self.state["pgid"], signal.SIGKILL)
            except OSError:
                pass
        if _state_file().exists():
            _state_file().unlink()

    # -- talking to it ---------------------------------------------------
    def rcon(self):
        if not self._rcon:
            self._rcon = Rcon("127.0.0.1", self.state["rcon_port"], self.state["password"])
        return self._rcon

    def command(self, text):
        return self.rcon().command(text)

    def lua(self, code, mod=False):
        """Run Lua; its rcon.print output comes back. mod=True runs inside the mod
        (its storage, its require'd modules via package.loaded). A code that starts
        with '=' is an expression whose value is printed with serpent."""
        code = code.strip()
        if code.startswith("="):
            code = f"rcon.print(serpent.line(({code[1:]}), {{comment = false}}))"
        prefix = f"__{MOD_NAME}__ " if mod else ""
        out = self.command(f"/silent-command {prefix}{code}")
        if out.startswith("Cannot execute command."):
            raise FactorioError(out.strip())
        return out.rstrip("\n")

    def tick(self):
        return int(self.lua("rcon.print(game.tick)"))

    def run_ticks(self, n, speed=64, timeout=None):
        """Advance exactly n ticks as fast as the machine allows, then pause."""
        start = self.tick()
        self.lua(f"game.speed = {speed}; game.tick_paused = true; game.ticks_to_run = {int(n)}")
        deadline = time.time() + (timeout or max(30, n / 60 * 2))
        while time.time() < deadline:
            t = self.tick()
            if t >= start + n:
                break
            time.sleep(0.2)
        else:
            raise FactorioError(f"run_ticks: stuck at tick {self.tick()} (wanted {start + n})")
        self.lua("game.speed = 1")
        return self.tick()

    def resume(self):
        self.lua("game.tick_paused = false; game.speed = 1")

    def save(self, name):
        # the server fails (and quits) if its saves folder does not exist yet
        (data_dir() / "data" / "saves").mkdir(parents=True, exist_ok=True)
        out = self.command(f"/server-save {name}")
        return str(data_dir() / "data" / "saves" / f"{name}.zip"), out

    def tail(self, n=50, grep=None):
        path = Path(self.state.get("log", data_dir() / "server.out"))
        lines = path.read_text(errors="replace").splitlines() if path.exists() else []
        cur = data_dir() / "data" / "factorio-current.log"
        if cur.exists():
            lines += cur.read_text(errors="replace").splitlines()
        if grep:
            lines = [l for l in lines if re.search(grep, l, re.I)]
        return "\n".join(lines[-n:])

    def errors(self):
        """Lua or mod errors seen in the logs so far."""
        return self.tail(200, grep=r"(Error|error while running|__the-old-company__/.*:\d+:)")

    def status(self):
        code = (
            "local o = {tick = game.tick, speed = game.speed, paused = game.tick_paused,"
            " players = #game.connected_players, surface = game.surfaces['toc-valley'] ~= nil, ruins = {}}"
            " for id, r in pairs(storage.ruins or {}) do o.ruins[id] = r.state end"
            " if storage.radio then o.radio_sent = #(storage.radio.log or {}); o.radio_queued = #(storage.radio.queue or {}) end"
            " rcon.print(helpers.table_to_json(o))"
        )
        st = json.loads(self.lua(code, mod=True))
        st["source"] = self.state["source"]
        return st
