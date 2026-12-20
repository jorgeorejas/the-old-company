#!/usr/bin/env -S /opt/homebrew/bin/bash
# Genera las tomas de cada icono con Vertex: art/icons/make.sh <carpeta-de-trabajo> [nombre…]
# Necesita las referencias preparadas por refs.py en <carpeta>/refs.
set -uo pipefail
W="${1:?carpeta}"; shift; REF="$W/refs"; ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$W/raw"
ITEM="The attached images are official Factorio game icons, shown enlarged on magenta. Make ONE new Factorio icon in exactly their style: realistic pre-rendered 3D, slight 3/4 view from above, soft light from the top left, weathered muted desaturated materials with dirt and rust, a thin dark ambient-occlusion edge, no drawn outline, no text or letters. It must read clearly when shrunk to 64x64 pixels: bold simple shapes, a few large parts, strong silhouette. The subject is centered, alone, and fills about 90% of the square. No ground, no cast shadow, no background: flat solid magenta #FF00FF everywhere around it. Subject:"
TECH="The attached images include official Factorio technology icons (256 px) and item icons, shown on magenta. Make ONE new Factorio technology icon in exactly the style of the technology icons: realistic pre-rendered 3D, seen a bit from above, soft light from the top left, weathered muted materials, rust and dirt, one warm accent at most, no text. A small scene of two or three parts that touch, centered, filling about 95% of the square. No ground plane, no background: flat solid magenta #FF00FF everywhere around it. Subject:"
declare -A P R
P[washed-coal]="$ITEM four or five separate lumps of washed coal scattered over the square with gaps between them, laid out like the vanilla coal icon (first image), same lump size and angular broken shapes, but cleaner and glossier, black with a slight cool blue-grey sheen, a few clear water droplets on the lumps."
R[washed-coal]="coal stone iron-ore stone-brick"
P[coal-washery]="$ITEM an old 19th-century coal washery building as a compact icon, like the last attached sprite: red-brick house with a dark slate gable roof, a tall brick chimney with a rusty cap, a riveted iron jig tank of dark water with a timber rocking beam and a flywheel, a timber hopper with coal."
R[coal-washery]="stone-furnace boiler storage-tank offshore-pump steam-engine washery-sprite"
P[lime-kiln]="$ITEM a squat old stone lime kiln shaped like a short bottle or cone of rough grey-cream stone blocks, with a dark arched mouth at the front glowing orange inside."
R[lime-kiln]="stone-furnace stone stone-brick boiler burner-mining-drill"
P[incline-tub]="$ITEM a small old iron mine tub (a little open mining wagon) on four small iron wheels, riveted and rusty, half full of grey stone lumps, seen slightly from the side."
R[incline-tub]="cargo-wagon iron-chest stone burner-mining-drill"
P[flooded-shaft]="$ITEM the round red-brick collar of an old mine shaft seen from above at an angle, filled with dark still water, with a small timber headframe (two legs and a crossbeam with a pulley wheel) standing over it."
R[flooded-shaft]="offshore-pump storage-tank stone-brick wooden-chest pipe"
P[archive-box]="$ITEM an old wooden filing crate with iron corners, open at the top, with bundles of yellowed paper ledgers and folders sticking out."
R[archive-box]="wooden-chest iron-chest stone-brick cargo-wagon"
P[company-boiler]="$ITEM an old horizontal riveted iron steam boiler, dark grey-green and rusty, with a round red-orange painted firebox door at the front and a short chimney stub on top."
R[company-boiler]="boiler storage-tank steam-engine stone-furnace pipe"
P[pithead]="$ITEM a riveted iron storage bin like the vanilla iron chest, square and sturdy, dark weathered iron with heavier rivets, and a faded painted stencil band on the front (just a pale stripe, no readable letters)."
R[pithead]="iron-chest wooden-chest cargo-wagon storage-tank"
P[coal-bunker]="$ITEM an open square timber bunker of dark weathered planks with iron corner straps, heaped full of glossy black washed coal with a slight blue-grey sheen."
R[coal-bunker]="wooden-chest coal iron-chest stone-brick"
P[brick-stack]="$ITEM a neat cube-shaped stack of red-brown clay bricks on a small wooden pallet, bricks in interlocking courses, a few chipped corners."
R[brick-stack]="stone-brick wooden-chest stone iron-chest"
P[tech-coal-washing]="$TECH a heap of glossy black washed coal with a blue-grey sheen in front of a small old riveted iron washing tank full of dark water, with a timber rocking beam over the tank and water splashing."
R[tech-coal-washing]="tech-steam-power tech-advanced-material-processing tech-logistics coal storage-tank"
P[tech-company-brickwork]="$TECH a neat stack of red-brown clay bricks on a wooden pallet in front, and behind it a small squat stone lime kiln with a dark arched mouth glowing orange and a wisp of smoke."
R[tech-company-brickwork]="tech-advanced-material-processing tech-steam-power tech-logistics stone-brick stone-furnace"
P[opt-coal-washery-a]="$ITEM an icon render of an old coal washery, framed close like the vanilla boiler and steam-engine icons, NOT a shrunk map sprite: the hero is a riveted iron jig tank of dark water with a timber rocking beam and a rusty flywheel, standing in front of a short stretch of red-brick wall with the dark slate roof edge just behind it. No chimney. No ground, no base slab. Few big parts that read at 64 px. The last attached image only shows the building's look and materials."
R[opt-coal-washery-a]="boiler steam-engine offshore-pump stone-furnace washery-sprite"
P[opt-coal-washery-b]="$ITEM an icon render of an old coal washery building, framed close like the vanilla boiler and chemical-plant icons, NOT a shrunk map sprite: a compact red-brick house with a dark slate gable roof, a short stubby brick chimney (cut short, it just touches the top edge), and a riveted iron jig tank with a timber rocking beam and flywheel on its front-right side. Simplified, few big parts, the body fills the whole square. No ground, no base slab. The last attached image only shows the building's look and materials."
R[opt-coal-washery-b]="boiler chemical-plant steam-engine stone-furnace washery-sprite"
P[opt-pithead-a]="$ITEM a storage container of the same family as the vanilla chests (same box shape and 3/4 view from above): a riveted dark iron bin, and standing on its lid a small timber headframe with a rusty iron winding wheel on top, so it reads as a mine pithead store. No letters."
R[opt-pithead-a]="iron-chest wooden-chest steel-chest burner-mining-drill"
P[opt-pithead-b]="$ITEM a storage container of the same family as the vanilla chests (same box shape and 3/4 view from above): an old ore bin of dark weathered timber planks held by riveted iron corner straps, its top heaped with dark grey ore and coal, and a broad faded red-orange painted band across the front like the colour band of the logistic chests. No letters."
R[opt-pithead-b]="wooden-chest iron-chest passive-provider-chest steel-chest coal"
P[opt-pithead-c]="$ITEM a mine pithead store: a short squat riveted dark iron bin at the bottom (the lower half of the square, same family as the vanilla iron chest), and rising tall above it a timber headframe of two slanted legs with a big rusty iron winding wheel at the top, which takes the upper half of the square so the silhouette is clearly taller than a chest. No letters."
R[opt-pithead-c]="iron-chest wooden-chest steel-chest burner-mining-drill"
P[spoil-heap]="$ITEM a heap of grey-brown waste stone and dark shale from a coal washery, a few big angular rocks on top of smaller rubble, with a short weathered timber board leaning against the back of the heap. Reads as rubble, not coal: dull grey and brown, no shine."
R[spoil-heap]="stone coal wooden-chest stone-brick"
P[relay-radio]="$ITEM an old 1930s field radio transceiver relay set: a squat box case of brown bakelite with riveted dark iron corners, one big round dial with a warm glowing amber window on the front, a short whip antenna sticking up from the top corner, and a small faded red-orange band across the case. It is a toolbar button that must read at 32 pixels: very bold simple silhouette, only three big parts (case, dial, antenna), almost no fine detail. No letters."
R[relay-radio]="radar small-lamp programmable-speaker iron-chest"
NAMES=("$@"); [ ${#NAMES[@]} -eq 0 ] && NAMES=("${!P[@]}")
for n in "${NAMES[@]}"; do
  refs=(); for r in ${R[$n]}; do refs+=("$REF/$r.png"); done
  for t in 1 2; do
    ( ASPECT=1:1 SIZE=1K "$ROOT/vertex-gen.sh" gemini-3-pro-image "${P[$n]}" "$W/raw/$n-$t.png" "${refs[@]}" >/dev/null 2>"$W/raw/$n-$t.log" && echo "ok $n-$t" || echo "FAIL $n-$t: $(tail -1 "$W/raw/$n-$t.log")" ) &
    while [ "$(jobs -r | wc -l)" -ge 8 ]; do sleep 1; done
  done
done
wait
