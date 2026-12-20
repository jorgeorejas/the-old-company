"""Pictures of the game drawn without a game window.

The headless server cannot render, so instead of asking a client to take a
screenshot we ask the server, by RCON, what is there (tiles, entities, their
direction and variation) and draw it here with Pillow, from the game's own
sprites:

  * the sprite definitions come from data.raw, dumped once by the same Factorio
    binary with --dump-data (no window, no sound; cached until the mod changes);
  * the PNGs are read from the game's data folder (base, core, space-age...) and
    from the mod in the repo.

Two styles:

  * "sprites" (default): tiles and entities with their real sprites and shadows,
    first frame of each animation, daylight. What is not drawn: tile transitions
    (edges between tiles are hard), decoratives, smoke, lights, the GUI. An
    entity whose sprite cannot be worked out is drawn as a box in its map colour.
  * "map": the map view, one colour per tile and entities as boxes in their map
    colours. Cheap, so it is good for big areas (a whole island).

    python -m tools.factorio render --at lavadero=-910,-850@1      # with a server running
    python -m tools.factorio screens                               # the Act I set, drawn this way
"""
import hashlib
import json
import math
import os
import subprocess
import time
from pathlib import Path

from .server import MOD_DIR, MOD_NAME, FactorioError, binary, data_dir

TILE = 32  # pixels per tile at zoom 1, as in the game
DIRS4 = ["north", "east", "south", "west"]
SHADOW_ALPHA = 0.55


# ---------------------------------------------------------------- data.raw dump

def game_data_dir():
    """The game's own data folder (data/base, data/core, ...), next to the binary."""
    env = os.environ.get("FACTORIO_DATA")
    if env:
        return Path(env)
    b = binary().resolve()
    for p in b.parents:
        if (p / "data" / "base").is_dir():
            return p / "data"
    raise FactorioError(f"cannot find the game's data folder near {b} (set FACTORIO_DATA)")


def _mod_stamp():
    """Changes whenever the mod (or the mod list) changes."""
    h = hashlib.sha1()
    for p in sorted(MOD_DIR.rglob("*")):
        if p.is_file() and p.suffix in (".lua", ".json", ".cfg", ".png"):
            st = p.stat()
            h.update(f"{p.relative_to(MOD_DIR)}:{st.st_size}:{int(st.st_mtime)}".encode())
    ml = data_dir() / "mods" / "mod-list.json"
    if ml.exists():
        h.update(ml.read_bytes())
    try:
        h.update(str(binary().stat().st_mtime).encode())
    except FactorioError:
        pass
    return h.hexdigest()


def data_raw(refresh=False):
    """data.raw as a dict, dumped by the game (`--dump-data`) and cached under <data>/dump/."""
    from .server import _prepare
    d = data_dir()
    _prepare(d)  # mods folder with the mod linked, mod-list.json
    dump = d / "dump"
    out = dump / "data" / "script-output" / "data-raw-dump.json"
    stamp_file = dump / "stamp"
    stamp = _mod_stamp()
    if not refresh and out.exists() and stamp_file.exists() and stamp_file.read_text() == stamp:
        return json.loads(out.read_text())
    (dump / "data").mkdir(parents=True, exist_ok=True)
    # its own write-data, so it never clashes with a running test server's lock
    (dump / "config.ini").write_text(f"[path]\nwrite-data={dump / 'data'}\n")
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    t0 = time.time()
    with open(dump / "dump.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(dump / "config.ini"), "--mod-directory", str(d / "mods"),
                            "--dump-data"], stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                           env=env, timeout=600)
    if not out.exists():
        tail = (dump / "dump.out").read_text(errors="replace").splitlines()[-20:]
        raise FactorioError(f"--dump-data wrote nothing (exit {r.returncode}):\n" + "\n".join(tail))
    stamp_file.write_text(stamp)
    raw = json.loads(out.read_text())
    raw.setdefault("_meta", {})["dump_seconds"] = round(time.time() - t0, 1)
    return raw


# ---------------------------------------------------------------- export from the game

EXPORT = r"""
local S, X1, Y1, X2, Y2, STEP, PATH = %s, %d, %d, %d, %d, %d, %s
local s = game.surfaces[S] or game.surfaces[1]
local cx, cy = (X1 + X2) / 2, (Y1 + Y2) / 2
local r = math.ceil(math.max(X2 - X1, Y2 - Y1) / 64) + 1
s.request_to_generate_chunks({cx, cy}, r)
s.force_generate_chunk_requests()
local area = {{X1, Y1}, {X2, Y2}}
local names, idx, rows = {}, {}, {}
for y = Y1, Y2 - 1, STEP do
  local row, last, run = {}, nil, 0
  for x = X1, X2 - 1, STEP do
    local n = s.get_tile(x, y).name
    if n ~= last then
      if last then row[#row + 1] = idx[last]; row[#row + 1] = run end
      if not idx[n] then names[#names + 1] = n; idx[n] = #names end
      last, run = n, 1
    else run = run + 1 end
  end
  row[#row + 1] = idx[last]; row[#row + 1] = run
  rows[#rows + 1] = row
end
local tcol = {}
for _, n in pairs(names) do
  local c = prototypes.tile[n].map_color
  tcol[n] = {c.r, c.g, c.b}
end
local ents, ecol = {}, {}
for _, e in pairs(s.find_entities_filtered{area = area}) do
  if e.valid and e.type ~= "character-corpse" then
    local o = {n = e.name, t = e.type, x = e.position.x, y = e.position.y}
    local ok, v
    ok, v = pcall(function() return e.direction end); if ok and v then o.d = v end
    ok, v = pcall(function() return e.orientation end); if ok and v then o.o = v end
    ok, v = pcall(function() return e.graphics_variation end); if ok and v then o.v = v end
    if e.type == "resource" then o.a = e.amount end
    if e.type == "item-entity" then ok, v = pcall(function() return e.stack.name end); if ok then o.i = v end end
    ok, v = pcall(function() return e.status end); if ok and v then o.s = v end
    ok, v = pcall(function() return e.energy end); if ok and v and v > 0 then o.e = 1 end
    if e.type == "cliff" then o.c = e.cliff_orientation end
    if e.type == "tree" then ok, v = pcall(function() return e.tree_stage_index end); if ok then o.ts = v end end
    local bb = e.bounding_box
    o.b = {bb.left_top.x, bb.left_top.y, bb.right_bottom.x, bb.right_bottom.y}
    ents[#ents + 1] = o
    if not ecol[e.name] then
      local p = prototypes.entity[e.name]
      local c = p.friendly_map_color or p.map_color or p.enemy_map_color
      ecol[e.name] = c and {c.r, c.g, c.b} or false
    end
  end
end
-- the map's pins (chart tags) and the words drawn on the map (render_mode "chart"): v0.14.4
local tags = {}
for _, t in pairs(game.forces.player.find_chart_tags(s, area)) do
  local o = {x = t.position.x, y = t.position.y, text = t.text}
  if t.icon then o.icon = {type = t.icon.type or "item", name = t.icon.name} end
  tags[#tags + 1] = o
end
local words = {}
for _, mod in pairs({"the-old-company"}) do
  local ok, objs = pcall(rendering.get_all_objects, mod)
  for _, ro in pairs(ok and objs or {}) do
    if ro.valid and ro.type == "text" and ro.render_mode == "chart" and ro.surface == s then
      local tp = ro.target and ro.target.position
      if tp and tp.x >= X1 and tp.x <= X2 and tp.y >= Y1 and tp.y <= Y2 then
        local c = ro.color
        words[#words + 1] = {x = tp.x, y = tp.y, text = ro.text, scale = ro.scale, color = c and {c.r, c.g, c.b}}
      end
    end
  end
end
local working = defines.entity_status.working
local out = {working = working, tags = tags, words = words, area = {X1, Y1, X2, Y2}, step = STEP, surface = s.name, tile_names = names, tiles = rows,
             tile_colors = tcol, entities = ents, entity_colors = ecol, tick = game.tick,
             daytime = s.daytime}
helpers.write_file(PATH, helpers.table_to_json(out), false, 0)
rcon.print(#ents)
"""


def export(f, x1, y1, x2, y2, surface="toc-valley", step=1):
    """What is in the area: tiles (run-length rows) and entities. Written by the server to its
    script-output (RCON replies are too small for it) and read back here."""
    rel = "toc-render/export.json"
    path = data_dir() / "data" / "script-output" / rel
    if path.exists():
        path.unlink()
    f.lua(EXPORT % (json.dumps(surface), math.floor(x1), math.floor(y1), math.ceil(x2), math.ceil(y2),
                    max(1, int(step)), json.dumps(rel)))
    deadline = time.time() + 30
    while time.time() < deadline:
        if path.exists() and path.stat().st_size > 0:
            try:
                return json.loads(path.read_text())
            except ValueError:
                pass
        time.sleep(0.2)
    raise FactorioError(f"export not written: {path}")


def tile_grid(ex):
    """[[tile name per column] per row] from the run-length rows."""
    names = ex["tile_names"]
    grid = []
    for row in ex["tiles"]:
        line = []
        for i in range(0, len(row), 2):
            line += [names[row[i] - 1]] * row[i + 1]
        grid.append(line)
    return grid


# ---------------------------------------------------------------- sprite definitions

def _vec(v, default=(0.0, 0.0)):
    if v is None:
        return default
    if isinstance(v, dict):
        return float(v.get("x", v.get(1, 0))), float(v.get("y", v.get(2, 0)))
    return float(v[0]), float(v[1])


def _size(s):
    if "size" in s:
        sz = s["size"]
        if isinstance(sz, (int, float)):
            return int(sz), int(sz)
        w, h = _vec(sz)
        return int(w), int(h)
    return int(s.get("width", 0)), int(s.get("height", 0))


def _is_sprite(s):
    return isinstance(s, dict) and ("filename" in s or "filenames" in s or "stripes" in s or "layers" in s
                                    or "sheet" in s or "sheets" in s)


def _frame(s, index, line_length=None):
    """A frame (filename, left, top, w, h) of a sprite, animation or sheet, by index."""
    w, h = _size(s)
    x0, y0 = _vec(s.get("position"), (s.get("x", 0), s.get("y", 0)))
    ll = s.get("line_length") or line_length or s.get("frame_count") or s.get("direction_count") \
        or s.get("variation_count") or 1
    ll = max(1, int(ll))
    col, row = index % ll, index // ll
    if "stripes" in s:
        # stripes: files laid one after another, each width_in_frames x height_in_frames
        for st in s["stripes"]:
            per_row = int(st.get("width_in_frames", 1))
            rows = int(st.get("height_in_frames", 1))
            n = per_row * rows
            if index < n:
                return st["filename"], st.get("x", 0) + (index % per_row) * w, st.get("y", 0) + (index // per_row) * h, w, h
            index -= n
        st = s["stripes"][0]
        return st["filename"], st.get("x", 0), st.get("y", 0), w, h
    if "filenames" in s:
        lpf = max(1, int(s.get("lines_per_file", 1)))
        files = s["filenames"]
        return files[min(row // lpf, len(files) - 1)], x0 + col * w, y0 + (row % lpf) * h, w, h
    return s["filename"], x0 + col * w, y0 + row * h, w, h


class Layer:
    __slots__ = ("file", "box", "scale", "shift", "shadow", "tint", "blend")

    def __init__(self, s, index=0, line_length=None):
        fn, left, top, w, h = _frame(s, index, line_length)
        self.file, self.box = fn, (int(left), int(top), int(left) + w, int(top) + h)
        self.scale = float(s.get("scale", 1))
        self.shift = _vec(s.get("shift"))
        self.shadow = bool(s.get("draw_as_shadow"))
        t = s.get("tint")
        self.tint = None
        if t:
            if isinstance(t, dict):
                t = [t.get("r", 1), t.get("g", 1), t.get("b", 1), t.get("a", 1)]
            t = [float(c) for c in t] + [1.0] * (4 - len(t))
            if max(t[:3]) > 1:
                t = [c / 255 for c in t[:3]] + [t[3] / 255 if t[3] > 1 else t[3]]
            if t[:3] != [1.0, 1.0, 1.0]:
                self.tint = t
        self.blend = s.get("blend_mode")


def layers(s, index=0, line_length=None):
    """All drawable layers of a sprite-like definition, frame `index`."""
    if not isinstance(s, dict):
        return []
    if "layers" in s:
        out = []
        for l in s["layers"]:
            out += layers(l, index, line_length)
        return out
    if "sheets" in s:
        out = []
        for l in s["sheets"]:
            out += layers(l, index, line_length)
        return out
    if "sheet" in s and "filename" not in s:
        return layers(s["sheet"], index, line_length)
    if s.get("draw_as_glow") is False and s.get("draw_as_light"):
        return []
    if s.get("draw_as_light"):
        return []
    if "filename" in s or "filenames" in s or "stripes" in s:
        return [Layer(s, index, line_length)]
    return []


def dir4(d):
    """defines.direction (16 steps in 2.x) to 0..3."""
    return int(round((d or 0) / 4)) % 4


def four_way(g, d, frames_per_dir=1):
    """Sprite4Way / Animation4Way: north/east/south/west, a sheet with the four along x, or one for all."""
    if not isinstance(g, dict):
        return []
    k = DIRS4[dir4(d)]
    if any(n in g for n in DIRS4):
        sub = g.get(k) or g.get("north") or next(v for n, v in g.items() if n in DIRS4)
        return layers(sub)
    if "sheet" in g or "sheets" in g:
        sheets = g["sheets"] if "sheets" in g else [g["sheet"]]
        out = []
        for sh in sheets:
            n = int(sh.get("frames", 4))
            out += layers(sh, dir4(d) * n // 4 if n >= 4 else 0, line_length=n)
        return out
    return layers(g)


def rotated(g, orientation, frame_count=1):
    """RotatedSprite / RotatedAnimation: direction_count frames by orientation (0..1)."""
    n = int(g.get("direction_count", 1)) if isinstance(g, dict) else 1
    if isinstance(g, dict) and "layers" in g:
        out = []
        for l in g["layers"]:
            out += rotated(l, orientation, frame_count)
        return out
    i = int(round((orientation or 0) * n)) % max(1, n)
    fc = int(g.get("frame_count", 1)) if isinstance(g, dict) else 1
    return layers(g, i * fc, line_length=g.get("line_length") or (fc if fc > 1 else n))


def variations(g, v):
    """SpriteVariations / AnimationVariations: a list, or a sheet with variation_count along x."""
    if isinstance(g, list):
        return layers(g[v % len(g)]) if g else []
    if isinstance(g, dict):
        if "sheet" in g or "sheets" in g:
            sheets = g["sheets"] if "sheets" in g else [g["sheet"]]
            out = []
            for sh in sheets:
                n = int(sh.get("variation_count", 1))
                out += layers(sh, v % max(1, n), line_length=sh.get("line_length") or n)
            return out
        n = int(g.get("variation_count", 1))
        if n > 1 and "layers" not in g:
            return layers(g, v % n, line_length=g.get("line_length") or n)
        if "layers" in g:
            out = []
            for l in g["layers"]:
                ln = int(l.get("variation_count", 1))
                out += layers(l, v % max(1, ln), line_length=l.get("line_length") or ln) if ln > 1 else layers(l)
            return out
        return layers(g)
    return []


PIPE_KEYS = {  # connections (n, e, s, w) -> PipePictures key
    (0, 0, 0, 0): "straight_vertical_single", (1, 0, 1, 0): "straight_vertical", (0, 1, 0, 1): "straight_horizontal",
    (1, 1, 0, 0): "corner_up_right", (1, 0, 0, 1): "corner_up_left", (0, 1, 1, 0): "corner_down_right",
    (0, 0, 1, 1): "corner_down_left", (1, 1, 0, 1): "t_up", (0, 1, 1, 1): "t_down", (1, 1, 1, 0): "t_right",
    (1, 0, 1, 1): "t_left", (1, 1, 1, 1): "cross", (1, 0, 0, 0): "ending_up", (0, 0, 1, 0): "ending_down",
    (0, 1, 0, 0): "ending_right", (0, 0, 0, 1): "ending_left",
}

BELT_ROW = {0: 2, 4: 0, 8: 3, 12: 1}  # direction -> row of the belt animation set (north, east, south, west)


def entity_layers(proto, e, ctx=None):
    """Layers for one exported entity, or [] when we cannot tell (then it is drawn as a box).
    A working machine also gets the first frame of its working visualisations (fire, glow)."""
    ls = _entity_layers(proto, e, ctx)
    if ls and ctx and ctx.get("working") is not None and e.get("s") == ctx["working"]:
        g = proto.get("graphics_set") or {}
        for wv in g.get("working_visualisations") or []:
            if not isinstance(wv, dict) or wv.get("draw_as_light"):
                continue
            k = DIRS4[dir4(e.get("d", 0))] + "_animation"
            a = wv.get(k) or wv.get("animation")
            if a:
                try:
                    ls = ls + four_way(a, e.get("d", 0))
                except (KeyError, IndexError, TypeError, ValueError):
                    pass
    return ls


def _entity_layers(proto, e, ctx=None):
    t, d = proto.get("type"), e.get("d", 0)
    v = int(e.get("v") or 0)
    if v:
        v -= 1  # graphics_variation is 1-based
    else:
        v = int(abs(e["x"] * 7.3 + e["y"] * 13.1)) % 97
    g = proto.get("graphics_set") or {}
    try:
        if t == "resource":
            st = proto.get("stages")
            if not st:
                return []
            sh = st.get("sheet", st)
            nvar = int(sh.get("variation_count", 1))
            counts = proto.get("stage_counts") or []
            amount = e.get("a", 0)
            stage = len(counts) - 1 if counts else 0
            for i, c in enumerate(counts):
                if amount >= c:
                    stage = i
                    break
            return layers(sh, stage * nvar + v % nvar, line_length=nvar)
        if t == "tree":
            vs = proto.get("variations")
            if vs:
                tv = vs[v % len(vs)]
                out = []
                for k in ("trunk", "leaves"):
                    if k in tv:
                        out += layers(tv[k], 0)
                if "shadow" in tv:
                    for l in layers(tv["shadow"], 0):
                        l.shadow = True
                        out.insert(0, l)
                return out
            return variations(proto.get("pictures"), v)
        if t == "cliff":
            o = (proto.get("orientations") or {}).get(e.get("c") or "")
            if o:
                return variations(o.get("pictures") or o.get("pictures_lower") or [], v)
            return []
        if t in ("transport-belt",):
            bas = proto.get("belt_animation_set") or {}
            anim = bas.get("animation_set")
            if anim:
                fc = int(anim.get("frame_count", 1))
                return layers(anim, BELT_ROW.get(d, 0) * fc, line_length=anim.get("line_length") or fc)
        if t in ("pipe", "infinity-pipe") and ctx is not None:
            pics = proto.get("pictures") or {}
            x, y = e["x"], e["y"]
            conn = tuple(int((round(x + dx, 1), round(y + dy, 1)) in ctx.get("pipes", ()))
                         for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)))
            key = PIPE_KEYS.get(conn, "straight_vertical_single")
            if key in pics:
                return layers(pics[key])
        if t == "boiler":
            p = (proto.get("pictures") or {}).get(DIRS4[dir4(d)]) or {}
            return layers(p.get("structure") or {})
        if t == "lamp":
            return layers(proto.get("picture_on" if e.get("e") else "picture_off") or {})
        if t == "storage-tank":
            pics = proto.get("pictures") or {}
            return four_way(pics.get("picture") or {}, d)
        if t == "generator":
            pics = proto.get("pictures")
            if isinstance(pics, dict) and ("north" in pics or "east" in pics):
                # 2.1: pictures.north (also south) and pictures.east (also west)
                k = "east" if dir4(d) % 2 else "north"
                pk = pics.get(k) or pics.get("north") or pics.get("east") or {}
                return layers(pk.get("animation") or pk.get("structure") or pk)
            k = "horizontal_animation" if dir4(d) % 2 else "vertical_animation"
            return layers(proto.get(k) or proto.get("horizontal_animation") or {})
        if t == "wall":
            pics = proto.get("pictures") or {}
            return variations(pics.get("single") or pics.get("straight_vertical") or [], v)
        if t == "item-entity":
            return []  # drawn as its item icon (see Renderer.icon_layer)
        if t == "inserter":
            return four_way(proto.get("platform_picture") or {}, d)
        if t in ("electric-pole",):
            pics = proto.get("pictures") or {}
            return rotated(pics, 0) if pics else []
        if t in ("car", "locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"):
            pics = proto.get("pictures") or proto.get("animation") or {}
            if isinstance(pics, dict) and "rotated" in pics:
                pics = pics["rotated"]
            return rotated(pics, e.get("o", 0))
        if t in ("mining-drill",):
            a = g.get("animation") or proto.get("animations")
            if a:
                return four_way(a, d)
            return layers(proto.get("base_picture") or {})
        if t in ("splitter", "underground-belt", "loader", "loader-1x1"):
            st = proto.get("structure") or {}
            if "direction_in" in st:
                return four_way(st["direction_in"], d)
            return four_way(st, d)
        if t in ("simple-entity", "simple-entity-with-owner", "simple-entity-with-force"):
            if proto.get("pictures"):
                return variations(proto["pictures"], v)
            if proto.get("picture"):
                return four_way(proto["picture"], d)
            if proto.get("animations"):
                return variations(proto["animations"], v)
    except (KeyError, IndexError, TypeError, ValueError):
        return []
    # generic: the first key that holds a picture
    for key in ("animation", "working_animation", "idle_animation"):
        a = g.get(key)
        if a:
            return four_way(a, d)
    for key in ("picture", "pictures", "animation", "animations", "structure", "sprite", "sprites",
                "base_picture", "horizontal_animation", "power_on_animation", "integration_patch"):
        val = proto.get(key)
        if not val:
            continue
        try:
            if isinstance(val, list) or (isinstance(val, dict) and val.get("variation_count", 1) > 1):
                return variations(val, v)
            if isinstance(val, dict) and "direction_count" in val:
                return rotated(val, e.get("o", (d or 0) / 16))
            return four_way(val, d)
        except (KeyError, IndexError, TypeError, ValueError):
            continue
    return []


def tile_picture(proto, x, y):
    """(file, box, scale) of one tile's picture, or None."""
    if proto.get("effect"):
        return None  # water is drawn by a shader in the game; its map colour reads better than its sheet
    va = proto.get("variants") or {}
    mb = va.get("material_background")
    h = (x * 73856093) ^ (y * 19349663)
    if isinstance(mb, dict) and mb.get("picture"):
        n = max(1, int(mb.get("count", 1)))
        scale = float(mb.get("scale", 1))
        px = int(round(TILE / scale))
        ll = int(mb.get("line_length") or n)
        i = h % n
        return mb["picture"], (i % ll * px, i // ll * px, i % ll * px + px, i // ll * px + px), scale
    main = va.get("main")
    if isinstance(main, list) and main:
        m = next((m for m in main if int(m.get("size", 1)) == 1), main[0])
        size = int(m.get("size", 1))
        scale = float(m.get("scale", 1))
        px = int(round(TILE / scale))
        n = max(1, int(m.get("count", 1)))
        ll = int(m.get("line_length") or n)
        i = h % n
        return m["picture"], (i % ll * px * size, i // ll * px * size, i % ll * px * size + px, i // ll * px * size + px), scale
    return None


# ---------------------------------------------------------------- drawing

class Renderer:
    def __init__(self, raw, roots=None):
        self.raw = raw
        self.roots = roots or self.default_roots()
        self._img = {}
        self._crop = {}
        self.missing = set()
        self.boxed = set()

    @staticmethod
    def default_roots():
        gd = game_data_dir()
        roots = {p.name: p for p in gd.iterdir() if p.is_dir()}
        roots[MOD_NAME] = MOD_DIR
        return roots

    def entity_proto(self, name, typ=None):
        if typ and name in self.raw.get(typ, {}):
            return self.raw[typ][name]
        for k, v in self.raw.items():
            if isinstance(v, dict) and name in v and isinstance(v[name], dict) and v[name].get("type") == k:
                if k not in ("item", "recipe", "technology", "tile"):
                    return v[name]
        return None

    def map_marks(self, img, draw, ex, px, ppt):
        """The map's pins and its words, as the map view (M) shows them (v0.14.4): every pin a dark
        marker with its icon, drawn in the order the game made them (the last one on top); the
        words in the map's scale. Localised words are resolved from the mod's locale."""
        from PIL import ImageFont
        try:
            from .play import resolve
        except ImportError:  # pragma: no cover
            resolve = str
        for wd in ex.get("words") or []:
            text = wd["text"] if isinstance(wd["text"], str) else resolve(wd["text"])
            size = 20
            try:
                font = ImageFont.truetype("/System/Library/Fonts/Supplemental/Arial.ttf", size)
            except OSError:
                font = ImageFont.load_default()
            X, Y = px(wd["x"], wd["y"])
            col = tuple(int(c * 255) for c in (wd.get("color") or [0.85, 0.8, 0.7]))
            draw.text((X, Y), text, fill=col + (255,), font=font, anchor="mm", stroke_width=2, stroke_fill=(0, 0, 0, 255))
        for t in ex.get("tags") or []:
            X, Y = px(t["x"], t["y"])
            r = 15
            draw.ellipse([X - r, Y - r - 10, X + r, Y + r - 10], fill=(40, 40, 40, 255), outline=(230, 230, 230, 255), width=2)
            draw.polygon([(X - 8, Y - 2), (X + 8, Y - 2), (X, Y + 10)], fill=(230, 230, 230, 255))
            icon = t.get("icon") or {}
            drawn = False
            if icon.get("type", "item") == "item":
                for l in self.icon_layers(icon.get("name")):
                    im = self.image(l.file)
                    if im is not None:
                        sz = int(l.box[3] if l.box else im.height)
                        pc = im.crop((0, 0, sz, sz)).convert("RGBA").resize((22, 22))
                        _paste_clipped(img, pc, int(X - 11), int(Y - 21))
                        drawn = True
            if not drawn:
                # a virtual signal (the goal's check mark, the info sign): its shape in its colour
                name = icon.get("name") or ""
                col = (90, 220, 90, 255) if "check" in name else (120, 170, 255, 255)
                draw.line([(X - 7, Y - 10), (X - 2, Y - 4), (X + 8, Y - 17)], fill=col, width=4) if "check" in name \
                    else draw.text((X, Y - 10), "i", fill=col, anchor="mm")

    def icon_layers(self, item):
        """An item lying on the ground: its icon, half a tile wide."""
        for typ, protos in self.raw.items():
            if not isinstance(protos, dict) or item not in protos:
                continue
            p = protos[item]
            if not isinstance(p, dict) or "stack_size" not in p:
                continue
            icon, size = p.get("icon"), p.get("icon_size", 64)
            if not icon and p.get("icons"):
                icon, size = p["icons"][0].get("icon"), p["icons"][0].get("icon_size", size)
            if not icon:
                return []
            size = int(size)
            return [Layer({"filename": icon, "size": size, "scale": 16 / size})]
        return []

    def why(self, name):
        """Why an entity is drawn the way it is: its graphics keys and the layers found (for debugging)."""
        p = self.entity_proto(name)
        if not p:
            return {"name": name, "error": "no such entity in data.raw"}
        keys = {k: (sorted(v) if isinstance(v, dict) else type(v).__name__) for k, v in p.items()
                if any(w in k for w in ("pic", "anim", "sprite", "graphics", "structure", "variations", "stages",
                                        "orientations", "sheet"))}
        e = {"n": name, "t": p.get("type"), "x": 0.5, "y": 0.5, "d": 0, "b": [0, 0, 1, 1]}
        out = {"name": name, "type": p.get("type"), "graphics_keys": keys}
        try:
            ls = _entity_layers(p, e, {"pipes": set()})
            out["layers"] = [{"file": l.file, "box": l.box, "scale": l.scale, "shadow": l.shadow,
                              "found": self.image(l.file) is not None, "path": str(self.path(l.file))} for l in ls]
        except Exception as ex:  # noqa: BLE001 - this is the debugging aid
            out["exception"] = repr(ex)
        return out

    def path(self, fn):
        if fn.startswith("__"):
            mod, _, rest = fn[2:].partition("__/")
            root = self.roots.get(mod)
            if root is None:
                return None
            return root / rest
        return Path(fn)

    def image(self, fn):
        if fn in self._img:
            return self._img[fn]
        from PIL import Image
        p = self.path(fn)
        im = None
        if p is not None and p.exists():
            try:
                im = Image.open(p).convert("RGBA")
            except OSError:
                im = None
        if im is None:
            self.missing.add(fn)
        self._img[fn] = im
        return im

    def piece(self, layer, zoom):
        """The layer's frame, scaled to the output, tinted; shadows as translucent black."""
        key = (layer.file, layer.box, layer.scale, zoom, layer.shadow, tuple(layer.tint or ()))
        if key in self._crop:
            return self._crop[key]
        from PIL import Image
        im = self.image(layer.file)
        out = None
        if im is not None:
            box = (max(0, layer.box[0]), max(0, layer.box[1]), min(im.width, layer.box[2]), min(im.height, layer.box[3]))
            if box[2] > box[0] and box[3] > box[1]:
                c = im.crop(box)
                f = layer.scale * zoom
                w, h = max(1, round(c.width * f)), max(1, round(c.height * f))
                c = c.resize((w, h), Image.LANCZOS if f < 1 else Image.BILINEAR)
                if layer.shadow:
                    a = c.getchannel("A").point(lambda v: int(v * SHADOW_ALPHA))
                    c = Image.new("RGBA", c.size, (0, 0, 0, 0))
                    c.putalpha(a)
                elif layer.tint:
                    r, g, b, a = c.split()
                    t = layer.tint
                    r, g, b = (ch.point(lambda v, k=k: int(v * k)) for ch, k in ((r, t[0]), (g, t[1]), (b, t[2])))
                    c = Image.merge("RGBA", (r, g, b, a))
                out = c
        self._crop[key] = out
        return out

    def render(self, ex, cx, cy, zoom=1.0, size=(1920, 1200), style="sprites"):
        """Draw the export `ex` around (cx, cy) at `zoom` (1 = 32 px per tile) into an RGB image."""
        from PIL import Image, ImageDraw
        W, H = size
        ppt = TILE * zoom
        img = Image.new("RGBA", (W, H), (20, 20, 20, 255))
        x1, y1, x2, y2 = ex["area"]
        step = ex.get("step", 1)

        def px(x, y):
            return (x - cx) * ppt + W / 2, (y - cy) * ppt + H / 2

        # tiles: first the map colours (one pixel per sample, scaled up, so no seams), then the sprites
        grid = tile_grid(ex)
        tiles = self.raw.get("tile", {})
        draw = ImageDraw.Draw(img)

        def rgb(c):
            c = c or [0.2, 0.2, 0.2]
            return tuple(int(v * 255) if v <= 1 else int(v) for v in c[:3])

        cols = {n: rgb(c) for n, c in (ex.get("tile_colors") or {}).items()}
        if grid:
            base = Image.new("RGB", (len(grid[0]), len(grid)))
            base.putdata([cols.get(n, (50, 50, 50)) for row in grid for n in row])
            bx, by = px(x1, y1)
            bw, bh = round(base.width * step * ppt), round(base.height * step * ppt)
            if bw > 0 and bh > 0:
                img.paste(base.resize((bw, bh), Image.NEAREST).convert("RGBA"), (round(bx), round(by)))
        if style == "sprites" and step == 1:
            for j, row in enumerate(grid):
                ty = y1 + j
                for i, name in enumerate(row):
                    tx = x1 + i
                    X0, Y0 = px(tx, ty)
                    X1, Y1 = px(tx + 1, ty + 1)
                    X0, Y0, X1, Y1 = round(X0), round(Y0), round(X1), round(Y1)
                    if X0 >= W or Y0 >= H or X1 <= 0 or Y1 <= 0 or X1 <= X0 or Y1 <= Y0 or name not in tiles:
                        continue
                    tp = tile_picture(tiles[name], tx, ty)
                    if not tp:
                        continue
                    l = Layer.__new__(Layer)
                    l.file, l.box, l.scale, l.shift, l.shadow, l.tint, l.blend = tp[0], tp[1], tp[2], (0, 0), False, None, None
                    pic = self.piece(l, zoom)
                    if pic is None:
                        continue
                    if pic.size != (X1 - X0, Y1 - Y0):
                        pic = pic.resize((X1 - X0, Y1 - Y0))
                    img.paste(pic, (X0, Y0))

        ents = ex["entities"]
        ecol = ex.get("entity_colors") or {}

        def box(e, outline=True):
            b = e["b"]
            c = ecol.get(e["n"]) or [0.6, 0.6, 0.6]
            col = tuple(int(v * 255) if v <= 1 else int(v) for v in c[:3])
            a, bb = px(b[0], b[1]), px(b[2], b[3])
            draw.rectangle([a[0], a[1], max(a[0], bb[0] - 1), max(a[1], bb[1] - 1)], fill=col + (255,),
                           outline=(0, 0, 0, 255) if outline and ppt >= 8 else None)

        if style == "map":
            for e in sorted(ents, key=lambda e: (e["t"] != "resource", e["y"])):
                box(e, outline=False)
            self.map_marks(img, draw, ex, px, ppt)
            return img.convert("RGB")

        self.boxed = set()
        ctx = {"pipes": {(round(e["x"], 1), round(e["y"], 1)) for e in ents
                          if e["t"] in ("pipe", "pipe-to-ground", "infinity-pipe", "storage-tank", "pump",
                                        "offshore-pump", "boiler", "generator")}, "working": ex.get("working")}
        flat = ("resource", "transport-belt", "straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail",
                "legacy-straight-rail", "legacy-curved-rail", "rail-ramp", "elevated-straight-rail")
        plans = []
        for e in ents:
            p = self.entity_proto(e["n"], e["t"])
            ls = entity_layers(p, e, ctx) if p else []
            if e["t"] == "item-entity":
                ls = self.icon_layers(e.get("i"))
            ls = [l for l in ls if self.image(l.file) is not None]
            if not ls:
                self.boxed.add(e["n"])
            plans.append((e, ls))

        def draw_layers(e, ls, shadows):
            for l in ls:
                if l.shadow != shadows:
                    continue
                pc = self.piece(l, zoom)
                if pc is None:
                    continue
                X, Y = px(e["x"] + l.shift[0], e["y"] + l.shift[1])
                _paste_clipped(img, pc, int(round(X - pc.width / 2)), int(round(Y - pc.height / 2)))

        # ground things first (ores, belts, rails), then shadows, then the rest from north to south
        ground = [pl for pl in plans if pl[0]["t"] in flat]
        upright = [pl for pl in plans if pl[0]["t"] not in flat]
        for e, ls in sorted(ground, key=lambda pl: (pl[0]["t"] != "resource", pl[0]["y"])):
            if ls:
                draw_layers(e, ls, False)
            elif e["t"] != "resource":
                box(e)
        for e, ls in upright:
            draw_layers(e, ls, True)
        for e, ls in sorted(upright, key=lambda pl: (pl[0]["b"][3], pl[0]["x"])):
            if ls:
                draw_layers(e, ls, False)
            else:
                box(e)
        return img.convert("RGB")


def _paste_clipped(img, pc, x, y):
    """alpha_composite refuses negative offsets; crop the piece instead."""
    left, top = max(0, -x), max(0, -y)
    if left >= pc.width or top >= pc.height:
        return
    pc = pc.crop((left, top, pc.width, pc.height))
    x, y = x + left, y + top
    if x >= img.width or y >= img.height:
        return
    img.alpha_composite(pc, (x, y))


# ---------------------------------------------------------------- one call

_RENDERER = None


def renderer(refresh=False):
    global _RENDERER
    if _RENDERER is None or refresh:
        _RENDERER = Renderer(data_raw(refresh=refresh))
    return _RENDERER


def picture(f, x, y, zoom=1.0, size=(1920, 1200), style="sprites", surface="toc-valley"):
    """Draw the game around (x, y) as a client would see it at `zoom`; returns (image, info)."""
    W, H = size
    half_w, half_h = W / (2 * TILE * zoom) + 3, H / (2 * TILE * zoom) + 3
    step = 1
    if style == "map":
        step = max(1, int(1 / (zoom * TILE) * 1))  # one sample per output pixel at most
    ex = export(f, x - half_w, y - half_h, x + half_w, y + half_h, surface=surface, step=step)
    r = renderer()
    im = r.render(ex, x, y, zoom, size, style)
    return im, {"entities": len(ex["entities"]), "boxed": sorted(r.boxed), "missing": sorted(r.missing)[:20]}
