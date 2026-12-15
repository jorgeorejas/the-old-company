"""Repaint a Blender blockout with Vertex, keeping its exact silhouette.
usage (on the Mac, from the repo root):
  python3 art/blender/repaint.py <name> [takes=3] [extra_ref.png ...]
Reads art/<name>/blender.png (the stretched sprite from make_sprite.py), sends it
on magenta with our approved sprites as style references, and writes
art/<name>/vertex-N.png (clipped to the blockout's alpha, eroded 1 px) and
vertex-N-preview.png on a dirt colour."""
import sys, os, subprocess, tempfile
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
name = sys.argv[1]
takes = int(sys.argv[2]) if len(sys.argv) > 2 else 3
extra = sys.argv[3:]
D = f"{ROOT}/art/{name}"
SUBJECT = {
  "boiler": "an old Lancashire steam boiler of the mining Company: a long riveted iron shell, dark iron with rust at the seams, half sunk in a red-brick setting with stone coping, two round red-lead fire doors on the front iron plate, a steam dome with a pipe going back, a brass safety valve, a short rusty iron chimney at the back corner, water pipe stubs at both ends",
  "shaft": "the flooded shaft of an old coal mine: a round red-brick collar with stone coping full of still, dark, slightly green water, a weathered timber headframe over it with a rusty iron sheave wheel on the crossbeam and a rope down into the water, short iron pipe stubs in the middle of each side, on a dark stone apron",
  "pithead": "the mouth of an old drift coal mine: a small portal of rough grey stone blocks set into a grassy bank of earth, a black arched opening held by timber props, two narrow rails coming out and a heap of black coal at the mouth",
  "tub": "a small old riveted iron mine tub (a little open mining wagon) on four small iron wheels, rusty rim, half full of grey rock, standing on a short stub of narrow-gauge track on timber sleepers",
  "spoilheap": "a heap of grey-brown waste stone and dark shale from a coal washery, angular rocks on rubble, against a low weathered timber board at the back",
}[name]
PROMPT = ("The first image is a rough 3D blockout of a building for the game Factorio, on magenta. "
  "Repaint it as a finished Factorio entity sprite in exactly the style of the other attached images "
  "(Factorio-style pre-rendered 3D, top-down 3/4 view, soft light from the top left, muted weathered "
  "materials, dirt, rust, soot, moss, fine detail that still reads small). Keep EXACTLY the same "
  "outline, size, position, camera and parts as the blockout: do not move, add or remove anything, "
  "do not draw a ground shadow, keep the flat magenta #FF00FF background everywhere outside it. Subject: "
  + SUBJECT + ".")
refs = [f"{ROOT}/mod/the-old-company/graphics/entity/coal-washery.png",
        f"{ROOT}/mod/the-old-company/graphics/entity/lime-kiln.png"] + extra
base = Image.open(f"{D}/blender.png").convert("RGBA")
S = 1024
k = (S * 0.86) / max(base.size)
big = base.resize((round(base.width * k), round(base.height * k)), Image.LANCZOS)
ox, oy = (S - big.width) // 2, (S - big.height) // 2
tmp = tempfile.mkdtemp()
def on_magenta(im, path, size=None):
    if size:
        s = size / max(im.size); im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    bg = Image.new("RGBA", (max(im.size),) * 2, (255, 0, 255, 255))
    bg.alpha_composite(im, ((bg.width - im.width) // 2, (bg.height - im.height) // 2))
    bg.convert("RGB").save(path)
inp = f"{tmp}/input.png"
bg = Image.new("RGBA", (S, S), (255, 0, 255, 255)); bg.alpha_composite(big, (ox, oy)); bg.convert("RGB").save(inp)
ref_paths = []
for i, r in enumerate(refs):
    p = f"{tmp}/ref{i}.png"; on_magenta(Image.open(r).convert("RGBA"), p, 768); ref_paths.append(p)
alpha = base.split()[3].filter(ImageFilter.MinFilter(3))
shadow = Image.open(f"{D}/blender-shadow.png").convert("RGBA") if os.path.exists(f"{D}/blender-shadow.png") else None
start = 1
while os.path.exists(f"{D}/vertex-{start}.png"): start += 1
for t in range(start, start + takes):
    raw = f"{D}/vertex-{t}-raw.png"
    r = subprocess.run([f"{ROOT}/vertex-gen.sh", "gemini-3-pro-image", PROMPT, raw, inp] + ref_paths,
                       env={**os.environ, "ASPECT": "1:1", "SIZE": "1K"}, capture_output=True, text=True)
    if r.returncode != 0 or not os.path.exists(raw):
        print("FAIL", t, r.stderr.strip()[-300:]); continue
    out = Image.open(raw).convert("RGBA").resize((S, S), Image.LANCZOS)
    out = out.crop((ox, oy, ox + big.width, oy + big.height)).resize(base.size, Image.LANCZOS)
    out.putalpha(alpha)
    out.save(f"{D}/vertex-{t}.png")
    pv = Image.new("RGBA", base.size, (73, 66, 52, 255))
    if shadow: pv.alpha_composite(shadow)
    pv.alpha_composite(out); pv.save(f"{D}/vertex-{t}-preview.png")
    os.remove(raw)
    print("ok", f"{D}/vertex-{t}.png")
