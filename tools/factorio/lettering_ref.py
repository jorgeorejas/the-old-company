"""Reference shots of the game's own lettering, to judge the mod's signs against.

    python3 -m tools.factorio.lettering_ref [--out art/screens/maptext-ref]

Loads the test-only mod the-old-company-lettering (tools/factorio/test-mod/) and its
scenario lettering-ref: a plain map with two named train stops, display panels with
"Always show in Alt-mode" and "Show in chart" (the vanilla one, two bigger copies 2x1
and 3x1, and one toc-sign set up the same way), and machines with their Alt-mode icons.
A real client (muted, English) takes world shots at 1920x1080 without supersampling:
zoom 1 with Alt and without, zoom 0.5 with Alt.

It measures each panel caption (height and width of its letters, in pixels) at zoom 1
and 0.5 and writes measurements.json next to the shots.

What it cannot show: game.take_screenshot draws the world only, at the zoom it is
given, never the map view nor what hovering shows, so "Show in chart" and train stop
names on the map are checked by reading the entities back, not in a picture.
Needs the player's Factorio closed (Steam allows one).
"""
import json
import sys
import time
from pathlib import Path

from . import screens
from .server import REPO, Factorio

MOD = "the-old-company-lettering"
MOD_DIR = Path(__file__).resolve().parent / "test-mod" / MOD
SCENARIO = f"{MOD}/lettering-ref"
CENTER = (0, -2)
NAMES = ["display-panel", "display-panel (icon)", "display-panel (icon, other text)", "2x1 copy", "3x1 copy",
         "toc-sign (always show on)"]


def letters(im, x0, x1, y0, y1, bright=200):
    """Bounding box of the letter pixels (all channels above `bright`) in a box of a shot."""
    px = im.load()
    rows, cols = [], []
    for y in range(max(0, y0), min(im.height, y1)):
        for x in range(max(0, x0), min(im.width, x1)):
            if min(px[x, y][:3]) > bright:
                rows.append(y)
                cols.append(x)
    if not rows:
        return None
    return {"top": min(rows), "height_px": max(rows) - min(rows) + 1, "width_px": max(cols) - min(cols) + 1}


def measure(path, where, zoom):
    """Each caption's letters. The caption sits above the panel's sprite; the band starts
    just above the sprite's top (0.65 tiles over the centre) so no sprite pixel counts.
    The toc-sign's letters are parchment, not white, so its threshold is lower."""
    from PIL import Image
    im = Image.open(path).convert("RGB")
    pos = where["panels"] + ([where["sign"]] if where.get("sign") else [])
    out = {}
    for n, p in zip(NAMES, pos):
        sx = round((p["x"] - CENTER[0]) * 32 * zoom + 960)
        sy = round((p["y"] - CENTER[1]) * 32 * zoom + 540)
        top = sy - round(0.65 * 32 * zoom) - 1
        if n.startswith("toc-sign"):
            out[n] = letters(im, sx - 80, sx + 80, top - 24, top - 1, bright=165)
        else:
            out[n] = letters(im, sx - 80, sx + 80, top - 24, top - 1)
    return out


def main(argv):
    out = REPO / "art" / "screens" / "maptext-ref"
    if "--out" in argv:
        out = REPO / argv[argv.index("--out") + 1]
    if Factorio.running():
        Factorio.running().stop()
        time.sleep(2)
    f = Factorio.start(scenario=SCENARIO, extra_mods=[(MOD, MOD_DIR)])
    cl = screens.Client(f)
    try:
        cl.start(locale="en")
        where = json.loads(f.lua('remote.call("lettering", "where")'))
        s = screens.Shooter(f, cl, res=(1920, 1080), full_copy=True, anti_alias=False)
        s.small = out
        out.mkdir(parents=True, exist_ok=True)
        s.shot("vanilla-lettering_z1_alt", *CENTER, 1.0, alt=True)
        s.shot("vanilla-lettering_z1", *CENTER, 1.0, alt=False)
        s.shot("vanilla-lettering_z05_alt", *CENTER, 0.5, alt=True)
        meas = {"resolution": [1920, 1080], "anti_alias": False,
                "zoom 1": measure(s.full / "vanilla-lettering_z1_alt.png", where, 1.0),
                "zoom 0.5": measure(s.full / "vanilla-lettering_z05_alt.png", where, 0.5)}
        meas["entities"] = json.loads(f.lua(
            'local o = {} for _, e in pairs(game.surfaces.nauvis.find_entities_filtered{type = {"display-panel",'
            ' "train-stop"}}) do o[#o + 1] = {name = e.name, text = e.type == "display-panel" and e.display_panel_text'
            ' or e.backer_name, always_show = e.type == "display-panel" and e.display_panel_always_show or nil,'
            ' show_in_chart = e.type == "display-panel" and e.display_panel_show_in_chart or nil,'
            ' selection_box = e.prototype.selection_box} end rcon.print(helpers.table_to_json(o))'))
        meas["client"] = json.loads(f.lua(
            'local p = game.connected_players[1]; rcon.print(helpers.table_to_json({locale = p.locale,'
            ' window = {p.display_resolution.width, p.display_resolution.height}, ui_scale = p.display_scale}))'))
        (out / "measurements.json").write_text(json.dumps(meas, indent=1) + "\n")
        print(json.dumps(meas, indent=1))
        print("errors:", f.errors())
    finally:
        cl.stop()
        f.stop()


if __name__ == "__main__":
    main(sys.argv[1:])
