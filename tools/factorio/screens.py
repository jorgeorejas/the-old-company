"""Screenshots of the mod.

By default they are drawn without any game window (tools/factorio/render.py):
the headless server says what is in each view and the picture is composed here
from the game's own sprites. Nothing opens, nothing plays sound, and it works
while the player has Factorio open.

With client=True (or for anything with the GUI: --gui, the radio) they are taken
by a real Factorio client instead. The headless server cannot render, so a graphical client joins it over the
network (multiplayer on 127.0.0.1) and the server asks it, by RCON, to take
each picture with game.take_screenshot. The client has its own config and
write-data under <data>/client and uses the same private mod folder as the
server, so it never touches the player's saves, settings or mods.

Two things to know about the Steam build on macOS:
- Started from a shell, it asks Steam to restart it; Steam does, with the same
  arguments, so the client's pid is not the one we launched. We find it by its
  config path.
- It syncs player-data and the blueprint library with Steam Cloud. To make sure
  it never uploads anything, the client is killed (SIGKILL) instead of quit.

It refuses to start while another Factorio (the player's own game) is running:
Steam allows one copy of the game at a time.

Shots:
- the act1 set (default): each Act I ruin and the capsule before waking, then
  /toc-wake all, each ruin after, and the radio with its history open;
- named shots from that set ("washery-before", "radio", ...);
- targets: NAME=X,Y[@ZOOM], with an optional Lua snippet (setup) run first.

Judging text in the world (the client only): `--res 1920x1080` for the size of a
real screen, `--no-alt` for Alt mode off (game.take_screenshot's show_entity_info;
on by default), `--locale en` for the client's language (else the client takes
Steam's), `--full` to keep the repo copy at full size (a 960 px copy halves every
letter), `--no-aa` to skip the 2x supersampling, which the game on screen does not do.
With --gui, `--res` is also the client's window size (--window-size), to see a window on a
smaller screen. On a Mac the game works in points (Native DPI off): the window is that many
points, never bigger than the screen (macOS cuts it), and the shot is display_resolution.

Full-size PNGs go to <data>/screens/; 960 px copies go to art/screens/<branch>/
to commit and embed in a PR; the act1 set also writes a contact sheet to
art/screens/act1-<date>.png.
"""
import datetime
import json
import os
import re
import signal
import subprocess
import time
from pathlib import Path

from .server import REPO, Factorio, FactorioError, binary, data_dir

FULL = (1920, 1200)
SMALL_W = 960
RUINS = ["washery", "pumphouse", "limekilns", "incline", "minor1", "minor2"]
STEAM_APP_ID = "427520"
WAKE = ["washery", "pumphouse", "limekilns", "incline"]


def _pgrep():
    out = subprocess.run(["pgrep", "-fl", "MacOS/factorio"], capture_output=True, text=True).stdout
    # only the game itself (not a shell whose command line mentions it)
    return [l for l in out.splitlines() if l.split(None, 1)[1:] and
            l.split(None, 1)[1].startswith("/") and "factorio.app/Contents/MacOS/factorio" in l.split(None, 1)[1].split(" --")[0]]


def other_factorio():
    """Factorio processes that are not ours (the player's own game)."""
    mine = str(data_dir())
    return [l for l in _pgrep() if mine not in l]


def _client_pids():
    cfg = str(data_dir() / "client" / "config.ini")
    return [int(l.split()[0]) for l in _pgrep() if cfg in l]


def branch():
    try:
        b = subprocess.run(["git", "-C", str(REPO), "rev-parse", "--abbrev-ref", "HEAD"],
                           capture_output=True, text=True).stdout.strip()
    except OSError:
        b = ""
    return re.sub(r"[^A-Za-z0-9._-]+", "-", b or "local")


# Jorge asked (16 Dec 2026): the game always opens without sound.
MUTED = "[sound]\n" + "".join(f"{k}=0.000000\n" for k in (
    "master_volume", "music_volume", "ambient_volume", "game_effects_volume", "gui_effects_volume",
    "alert_volume", "environment_volume", "walking_sound_volume"))


class Client:
    def __init__(self, f):
        self.f = f
        self.dir = data_dir() / "client"

    def start(self, timeout=120, locale=None, window=None):
        if _client_pids():
            self.stop()
        others = [l for l in other_factorio() if "--start-server" not in l]
        if others:
            raise FactorioError("another Factorio is running (the player's game?); screenshots need it closed:\n"
                                + "\n".join(others))
        port = self.f.state.get("port") or self._server_port()
        (self.dir / "data").mkdir(parents=True, exist_ok=True)
        (self.dir / "config.ini").write_text(
            f"[path]\nwrite-data={self.dir / 'data'}\n[graphics]\nfullscreen=false\n"
            + (f"[general]\nlocale={locale}\n" if locale else "")
            + MUTED)
        pd = self.dir / "data" / "player-data.json"
        # A fresh name each launch, so a client left over from another run never gets
        # "User with your name is already in the game"; and the version this binary is,
        # so the "Updated to version" changelog screen doesn't open (Jorge saw both, 19 Dec 2026).
        pd.write_text(json.dumps({
            "service-username": f"toc-screens-{os.getpid()}",
            "last-played-version": {"game_version": "2.1.25", "build_version": 88022,
                                    "build_mode": "expansion", "platform": "mac-arm64"}}))
        log = self.dir / "data" / "factorio-current.log"
        if log.exists():
            log.unlink()
        # With the app id in the environment the Steam API does not ask Steam to relaunch
        # the game (which shows Steam's "custom arguments" prompt every time).
        env = dict(os.environ, SteamAppId=STEAM_APP_ID, SteamGameId=STEAM_APP_ID)
        with open(self.dir / "client.out", "w") as out:
            subprocess.Popen([str(binary()), "--config", str(self.dir / "config.ini"),
                              "--disable-audio", "--mod-directory", str(data_dir() / "mods"), "--mp-connect", f"127.0.0.1:{port}"]
                             + (["--window-size", f"{window[0]}x{window[1]}"] if window else []),
                             stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True, env=env)
        deadline = time.time() + timeout
        while time.time() < deadline:
            if self.f.lua("rcon.print(#game.connected_players)") not in ("", "0"):
                self.settle()
                return self
            time.sleep(1)
        self.stop()
        raise FactorioError("the client did not join the server in time; see " + str(log))

    def settle(self, seconds=10):
        """Let the game run live a moment after the join: a client still catching up
        never takes the picture the server asks for (seen 19 Dec 2026). Leaves it paused."""
        self.f.resume()
        time.sleep(seconds)
        self.f.lua("game.tick_paused = true")

    def _server_port(self):
        m = re.search(r'"--port" "(\d+)"', self.f.tail(400, grep="Program arguments"))
        if not m:
            raise FactorioError("cannot find the server's game port in its log")
        return int(m.group(1))

    def stop(self):
        for pid in _client_pids():
            try:
                os.kill(pid, signal.SIGKILL)
            except OSError:
                pass

    def output(self):
        return self.dir / "data" / "script-output"


def _wait_file(path, timeout=60):
    deadline, last = time.time() + timeout, -1
    while time.time() < deadline:
        if path.exists():
            size = path.stat().st_size
            if size > 0 and size == last:
                return path
            last = size
        time.sleep(0.5)
    raise FactorioError(f"screenshot not written: {path}")


class Shooter:
    def __init__(self, f, client, out_branch=None, res=None, alt=True, full_copy=False, anti_alias=True):
        self.f, self.client = f, client
        self.res, self.alt, self.full_copy, self.anti_alias = res or FULL, alt, full_copy, anti_alias
        self.full = data_dir() / "screens"
        self.small = REPO / "art" / "screens" / (out_branch or branch())
        self.full.mkdir(parents=True, exist_ok=True)
        self.small.mkdir(parents=True, exist_ok=True)
        self.taken = []
        self.places = self._places()

    def _places(self):
        import json
        code = ('local L = package.loaded["__the-old-company__/layout.lua"]; local o = {}'
                ' for _, r in pairs(L.ruins) do o[r.id] = {x = r.x, y = r.y, w = r.w, h = r.h} end'
                ' o.capsule = {x = L.capsule.x, y = L.capsule.y, w = 40, h = 30}'
                ' rcon.print(helpers.table_to_json(o))')
        try:
            return json.loads(self.f.lua(code, mod=True))
        except FactorioError:  # a scenario without the Valley (the lettering reference)
            return {}

    def zoom_for(self, w, h):
        return round(min(FULL[0] / (32 * (w + 24)), FULL[1] / (32 * (h + 20)), 2.0), 3)

    def shot(self, name, x, y, zoom, gui=False, setup=None, setup_mod=True, alt=None):
        if setup:
            self.f.lua(setup, mod=setup_mod)
        alt = self.alt if alt is None else alt
        r = max(self.res) / (32 * zoom) + 16
        self.f.lua(f"local p = game.connected_players[1]; p.force.chart(p.surface, {{{{{x - r}, {y - r}}}, {{{x + r}, {y + r}}}}})")
        self.f.run_ticks(120)
        rel = f"toc-screens/{name}.png"
        target = self.client.output() / rel
        if target.exists():
            target.unlink()
        # The GUI is drawn at the client's UI scale, so a smaller picture keeps it readable at 960 px.
        # The GUI is laid out for the client's window, so a GUI shot takes the window's size.
        res = self.res
        if gui:
            w, h = self.f.lua('local r = game.connected_players[1].display_resolution; rcon.print(r.width .. " " .. r.height)').split()
            res = (int(w), int(h))
        pos = "p.position" if gui else f"{{{x}, {y}}}"
        self.f.lua(f"local p = game.connected_players[1]; game.take_screenshot{{player = p, by_player = p, surface = p.surface,"
                   f" position = {pos}, zoom = {zoom}, resolution = {{{res[0]}, {res[1]}}},"
                   f" show_gui = {'true' if gui else 'false'}, show_entity_info = {'true' if alt else 'false'},"
                   f" anti_alias = {'true' if self.anti_alias else 'false'},"
                   f" daytime = 0, path = \"{rel}\"}}")
        self.f.run_ticks(5)
        _wait_file(target)
        from PIL import Image
        full = self.full / f"{name}.png"
        full.write_bytes(target.read_bytes())
        im = Image.open(full).convert("RGB")
        if not self.full_copy:
            im = im.resize((SMALL_W, round(im.height * SMALL_W / im.width)), Image.LANCZOS)
        small = self.small / f"{name}.png"
        # 256 colours keep a 960 px shot near 300 kB instead of 1.2 MB
        im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).save(small, optimize=True)
        self.taken.append((name, small))
        return small

    def place(self, pid, suffix=""):
        p = self.places[pid]
        return self.shot(pid + suffix, p["x"], p["y"], self.zoom_for(p["w"], p["h"]))

    def radio(self):
        self.f.lua('local p = game.connected_players[1]; local c = package.loaded["__the-old-company__/layout.lua"].capsule;'
                   ' p.teleport(p.surface.find_non_colliding_position("character", {c.x, c.y + 6}, 20, 1))', mod=True)
        self.f.lua('package.loaded["__the-old-company__/scripts/lib.lua"].show_history(game.connected_players[1], true)', mod=True)
        small = self.shot("radio", 0, 0, 1.0, gui=True)
        # and the radio panel itself at full size, readable
        loc = self.f.lua('local p = game.connected_players[1]; local l = p.gui.screen.toc_radio.location;'
                         ' rcon.print(l.x .. " " .. l.y .. " " .. p.display_scale)', mod=True).split()
        x, y, scale = int(float(loc[0])), int(float(loc[1])), float(loc[2])
        from PIL import Image
        im = Image.open(self.full / "radio.png")
        box = (max(0, x - 12), max(0, y - 12), min(im.width, x + int(560 * scale)), min(im.height, y + int(720 * scale)))
        panel = self.small / "radio-panel.png"
        im.convert("RGB").crop(box).save(panel, optimize=True)
        self.taken.append(("radio-panel", panel))
        return small

    def wake_all(self, seconds=60):
        self.f.command("/toc-wake all")
        self.f.run_ticks(seconds * 60)

    def act1_names(self):
        return ([f"{r}-before" for r in ["capsule"] + RUINS] + [f"{r}-after" for r in RUINS] + ["radio"])

    def named(self, name):
        if name == "radio":
            self.ensure_awake()  # so the history has messages
            return self.radio()
        base, _, when = name.partition("-")
        if base not in self.places:
            raise FactorioError(f"unknown shot {name!r}; known: {', '.join(self.act1_names())}")
        if when == "after":
            self.ensure_awake()
        return self.place(base, f"-{when}" if when else "")

    def ensure_awake(self):
        if not getattr(self, "_woke", False):
            self._woke = True
            self.wake_all()

    def contact_sheet(self, path, cols=3, thumb=480):
        from PIL import Image, ImageDraw
        items = self.taken
        th = round(thumb * FULL[1] / FULL[0])
        rows = (len(items) + cols - 1) // cols
        pad, label = 8, 22
        sheet = Image.new("RGB", (cols * (thumb + pad) + pad, rows * (th + label + pad) + pad), (24, 24, 24))
        d = ImageDraw.Draw(sheet)
        for i, (name, small) in enumerate(items):
            im = Image.open(small).convert("RGB").resize((thumb, th), Image.LANCZOS)
            x, y = pad + (i % cols) * (thumb + pad), pad + (i // cols) * (th + label + pad)
            d.text((x + 2, y + 4), name, fill=(230, 220, 200))
            sheet.paste(im, (x, y + label))
        path.parent.mkdir(parents=True, exist_ok=True)
        sheet.quantize(256, method=Image.Quantize.FASTOCTREE).save(path, optimize=True)
        return path


class Drawn(Shooter):
    """The same shots, drawn from the server's data by render.py: no client, no window."""

    def __init__(self, f, out_branch=None, style="sprites"):
        self.style = style
        self.notes = {}
        super().__init__(f, None, out_branch)

    def shot(self, name, x, y, zoom, gui=False, setup=None, setup_mod=True):
        if gui:
            raise FactorioError("the GUI can only be shot by a real client (use --client)")
        if setup:
            self.f.lua(setup, mod=setup_mod)
        from . import render
        im, info = render.picture(self.f, x, y, zoom, FULL, self.style)
        full = self.full / f"{name}.png"
        im.save(full)
        from PIL import Image
        small_im = im.resize((SMALL_W, round(im.height * SMALL_W / im.width)), Image.LANCZOS)
        small = self.small / f"{name}.png"
        small_im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).save(small, optimize=True)
        self.taken.append((name, small))
        if info["boxed"] or info["missing"]:
            self.notes[name] = {k: info[k] for k in ("boxed", "missing") if info[k]}
        return small

    def radio(self):
        raise FactorioError("the radio is GUI: shoot it with --client")


def parse_target(spec):
    """NAME=X,Y[@ZOOM]"""
    m = re.fullmatch(r"([\w.-]+)=(-?[\d.]+),(-?[\d.]+)(?:@([\d.]+))?", spec)
    if not m:
        raise FactorioError(f"bad target {spec!r}; use NAME=X,Y[@ZOOM]")
    return m.group(1), float(m.group(2)), float(m.group(3)), float(m.group(4) or 1)


def parse_res(spec):
    m = re.fullmatch(r"(\d+)x(\d+)", spec or "")
    if not m:
        raise FactorioError(f"bad resolution {spec!r}; use WxH, e.g. 1920x1080")
    return int(m.group(1)), int(m.group(2))


def run(names=None, targets=(), setup=None, save=None, scenario="debug", out_branch=None, gui=False, keep=False,
        client=False, style="sprites", res=None, alt=True, locale=None, full=False, aa=True):
    """Take shots and return the list of small PNG paths (and the contact sheet for the act1 set).
    Drawn headless unless client=True; the GUI (gui=True, the "radio" shot) always needs the client."""
    names = list(names or ())
    judged = res is not None or not alt or locale or full or not aa
    client = client or gui or "radio" in names or judged
    f = Factorio.running()
    started = False
    if f is None:
        f = Factorio.start(scenario=scenario, save=save)
        started = True
    cl = Client(f) if client else None
    try:
        if cl:
            # a GUI shot is as big as the client's window: with --gui, --res sets that window
            cl.start(locale=locale, window=parse_res(res) if (res and gui) else None)
            s = Shooter(f, cl, out_branch, res=parse_res(res) if res else None, alt=alt, full_copy=full,
                        anti_alias=aa)
        else:
            s = Drawn(f, out_branch, style)
        if setup:
            f.lua(setup, mod=True)
        act1 = not names and not targets
        if act1:
            for r in ["capsule"] + RUINS:
                s.place(r, "-before")
            s.wake_all()
            for r in RUINS:
                s.place(r, "-after")
            if cl:
                s.radio()
        for n in names or ():
            s.named(n)
        for t in targets:
            name, x, y, z = parse_target(t)
            s.shot(name, x, y, z, gui=gui)
        result = {"shots": [str(p) for _, p in s.taken], "full": str(s.full)}
        if act1:
            day = datetime.date.today().isoformat()
            result["sheet"] = str(s.contact_sheet(REPO / "art" / "screens" / f"act1-{day}.png"))
        result["mode"] = "client" if cl else f"drawn ({style})"
        if not cl:
            if act1:
                result["skipped"] = ["radio (GUI: use --client)"]
            if s.notes:
                result["drawn_as_boxes"] = s.notes
        result["ruins"] = f.status().get("ruins")
        result["errors"] = f.errors()
        return result
    finally:
        if not keep:
            if cl:
                cl.stop()
            if started:
                f.stop()
