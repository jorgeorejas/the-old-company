# Rail geometry in Factorio 2.1 (measured)

Measured on 2026-12-15 with the headless test server (`python3 -m tools.factorio`), Factorio **2.1.25** with `base`, `elevated-rails`, `quality`, `space-age`, `recycler`. Everything was built with `surface.create_entity` on a fresh `game.create_surface('railtest', ...)` covered in `lab-white`, and checked with `get_connected_rail`, `get_rail_end`, `get_rail_segment_end`, `get_rail_segment_length`, `get_rail_segment_signal` and real trains.

How the pieces were found: for each step, every candidate `{name, position, direction}` within ±8 tiles (±16 for ramps) was created, kept only if `previous.get_connected_rail{rail_direction=..., rail_connection_direction=...}` returned it, then destroyed. So every row below is a connection the engine accepts, not a guess. The search found exactly one candidate per step.

Coordinates: x grows east, y grows south. `defines.direction` has 16 values in 2.x: N=0, NE=2, E=4, SE=6, S=8, SW=10, W=12, NW=14 (odd values are the 22.5° in-betweens). `defines.rail_connection_direction`: left=0, straight=1, right=2.

## Basics

| Piece | What happens | Notes |
|---|---|---|
| `straight-rail` d=0 (N–S) | any position snaps to **odd** centre, e.g. `{0,0}` → `{1,1}` | 2 tiles long; occupies x 0..2, y 0..2 |
| `straight-rail` d=4 (E–W) | same, odd centre `{1,1}` | |
| `straight-rail` d=8 / d=12 | normalised to d=0 / d=4 | an orthogonal straight has only 2 real directions |
| `straight-rail` d=2 (diagonal) | snaps to **even** centre, e.g. `{1,1}` → `{2,2}` | |
| ends | `front` end = the way the direction points: N–S rail at `{1,-1}` d=0 has front end at `(1,-2)` dir 0, back end at `(1,0)` dir 8. E–W rail `{-1,1}` d=4: front `(0,1)` dir 4, back `(-2,1)` dir 12 | `rail.get_rail_end(defines.rail_direction.front).location` → `{position, direction, rail_layer}` |
| `rail_layer` | 0 = ground, 1 = elevated | |

## a) Straight lines and an at-grade crossing

| Line | Pieces | Result |
|---|---|---|
| N–S, x=1 | `straight-rail` at `{1, 2i+1}` d=0, i = -10..9 (y -19..19) | 20 pieces, one segment, `get_rail_segment_length()` = **40** |
| E–W, y=1 | `straight-rail` at `{2i+1, 1}` d=4, i = -10..9 (x -19..19) | all 20 placed **through** the N–S line: a flat crossing needs no special piece |

The crossing does not split segments: from `{1,-1}` the segment runs `front` to `{1,-19}` and `back` to `{1,19}`; the E–W line likewise runs `{-19,1}`..`{19,1}`. (Crossing rails share a block, as in the normal game.)

```lua
local s = game.surfaces.railtest
for i = -10, 9 do
  s.create_entity{name='straight-rail', position={1, 2*i+1}, direction=defines.direction.north, force='player'}
  s.create_entity{name='straight-rail', position={2*i+1, 1}, direction=defines.direction.east,  force='player'}
end
```

## b) Signals (right-hand running)

`rail-signal` and `rail-chain-signal` behave the same. A signal sits 1.5 tiles from the rail centre line, at a half-tile position along the track (`k + 0.5`), and **faces the train it protects** (its direction is opposite to the travel direction). Signals placed anywhere else are created but stay unattached (`#signal.get_connected_rails() == 0`), so always check that.

| Traffic | Side | Position (rail at `{rx, ry}`) | Direction | Seen as |
|---|---|---|---|---|
| going **north** | east | `{rx + 1.5, k + 0.5}` | `south` (8) | the segment south of it has it as `front/out` |
| going **south** | west | `{rx - 1.5, k + 0.5}` | `north` (0) | the segment south of it has it as `front/in` |
| going **east** | south | `{k + 0.5, ry + 1.5}` | `west` (12) | |
| going **west** | north | `{k + 0.5, ry - 1.5}` | `east` (4) | |

Example for the N–S rail at x=1 (pieces at y = …, -3, -1, 1, …): `rail-signal{2.5,-1.5}` d=8 (northbound), `rail-signal{-0.5,-1.5}` d=0 (southbound). For the E–W rail at y=1: `{-3.5,-0.5}` d=4 (westbound), `{-3.5,2.5}` d=12 (eastbound).

**Checked with a train:** with a single `rail-signal{60.5,-0.5}` d=4 (north side) on the E–W line, an eastbound train went to `no_path` (state 2): that signal makes the line one-way westbound. After replacing it with `rail-chain-signal{50.5,2.5}` d=12 and `rail-signal{60.5,2.5}` d=12 (south side), `recalculate_path()` found the path and the train drove through.

`rail.get_rail_segment_signal(rail_direction, in_else_out)` tells which segment end a signal guards: for a train moving `front` (north on a d=0 rail), the signal it obeys when leaving the segment is `get_rail_segment_signal(defines.rail_direction.front, false)`.

## c) 90° turns

The smallest 90° turn is four curved pieces: `curved-rail-a`, `curved-rail-b`, `curved-rail-b`, `curved-rail-a`, each joined with the **right** (or **left**) connection, then a straight joined with **straight**. No `half-diagonal-rail` or diagonal straight is needed for the tight turn (a longer turn can put diagonal `straight-rail` d=2/6/10/14 between the two `curved-rail-b`).

Positions are relative to the centre of the last straight before the turn (a `straight-rail` at `{x0, y0}`, odd coordinates). The exit straight's direction is shown normalised (4 = E–W, 0 = N–S).

| Turn | curved-rail-a | curved-rail-b | curved-rail-b | curved-rail-a | first straight after |
|---|---|---|---|---|---|
| **N → E** (right) | `(0,-3)` d=2 | `(2,-8)` d=2 | `(6,-12)` d=12 | `(11,-14)` d=12 | `(14,-14)` d=4 |
| N → W (left) | `(0,-3)` d=0 | `(-2,-8)` d=0 | `(-6,-12)` d=6 | `(-11,-14)` d=6 | `(-14,-14)` d=4 |
| E → S (right) | `(3,0)` d=6 | `(8,2)` d=6 | `(12,6)` d=0 | `(14,11)` d=0 | `(14,14)` d=0 |
| E → N (left) | `(3,0)` d=4 | `(8,-2)` d=4 | `(12,-6)` d=10 | `(14,-11)` d=10 | `(14,-14)` d=0 |
| S → W (right) | `(0,3)` d=10 | `(-2,8)` d=10 | `(-6,12)` d=4 | `(-11,14)` d=4 | `(-14,14)` d=4 |
| S → E (left) | `(0,3)` d=8 | `(2,8)` d=8 | `(6,12)` d=14 | `(11,14)` d=14 | `(14,14)` d=4 |
| W → N (right) | `(-3,0)` d=14 | `(-8,-2)` d=14 | `(-12,-6)` d=8 | `(-14,-11)` d=8 | `(-14,-14)` d=0 |
| W → S (left) | `(-3,0)` d=12 | `(-8,2)` d=12 | `(-12,6)` d=2 | `(-14,11)` d=2 | `(-14,14)` d=0 |

So a 90° turn moves the line 14 tiles along and 14 tiles across (centre of last straight → centre of first straight). Example, measured absolute: straight `{1,61}` d=0 → `curved-rail-a{1,58}` d=2 → `curved-rail-b{3,53}` d=2 → `curved-rail-b{7,49}` d=12 → `curved-rail-a{12,47}` d=12 → `straight-rail{15,47}` d=4.

## d) Turnout and passing loop

On an E–W main line at y=1 (straights at odd x), switch at the straight `{1,1}`: its `front` end has `straight` → `straight-rail{3,1}` and `left` → `curved-rail-a{4,1}`. A track switch is just a rail with two connections at the same end; nothing else to place.

**Parallel line 4 tiles north (centre to centre), the usual spacing (room for signals between):**

| # | Piece | Position | Dir | Joined by |
|---|---|---|---|---|
| 1 | `curved-rail-a` | `{4,1}` | 4 | left, from main `{1,1}` front |
| 2 | `half-diagonal-rail` | `{9,-1}` | 4 | straight |
| 3 | `curved-rail-a` | `{14,-3}` | 12 | right |
| 4.. | `straight-rail` | `{17,-3}`, `{19,-3}`, `{21,-3}`, `{23,-3}` … | 4 | straight |
| back 1 | `curved-rail-a` | `{26,-3}` | 6 | right |
| back 2 | `half-diagonal-rail` | `{31,-1}` | 6 | straight |
| back 3 | `curved-rail-a` | `{36,1}` | 14 | left; joins main `straight-rail{39,1}` |

The S-bend is 16 tiles long each way (from the switch straight's centre `x=1` to the loop's first straight `x=17`). With n loop straights the loop rejoins the main line `16 + 2n + 16` tiles after the switch. The whole loop above was placed while the main line stayed continuous (51 straights x -19..81).

**Closest spacing, 2 tiles centre to centre** (tracks touch, no room for signals): `curved-rail-a{4,1}` d=4 (left), `curved-rail-a{10,-1}` d=12 (right), straights at y=-1 from `{13,-1}`, back with `curved-rail-a{22,-1}` d=6 (right) and `curved-rail-a{28,1}` d=14 (left), joining main `{31,1}`. Placeable; not driven.

Wider: a second `half-diagonal-rail` (`{13,-3}` d=4 relative pattern) gives 6 tiles; `curved-rail-a, curved-rail-b, curved-rail-b, curved-rail-a` (left, left, right, right) gives 8 tiles over 20.

## e) Elevated rails (Space Age / elevated-rails)

Names: `rail-ramp`, `elevated-straight-rail`, `elevated-half-diagonal-rail`, `elevated-curved-rail-a`, `elevated-curved-rail-b`, `rail-support`. (There are also `dummy-*` versions; don't use them.)

| Piece | Position | Dir | Ends |
|---|---|---|---|
| ground `straight-rail` | … `{-43,1}`, `{-41,1}` | 4 | last ground end at x=-40 |
| `rail-ramp` (up, eastbound) | `{-32,1}` | 4 (east) | ground end `(-40,1)` layer 0, top end `(-24,1)` layer 1; **16 tiles long**, centre 8 from each end |
| `elevated-straight-rail` | `{-23,1}` … `{23,1}` (odd x, 24 pieces) | 4 | same grid as ground straights |
| `rail-ramp` (down) | `{32,1}` | **12** (west: a ramp points uphill) | top end `(24,1)`, ground end `(40,1)` layer 0 |
| ground `straight-rail` | `{41,1}`, `{43,1}` … | 4 | |

The elevated line passes over the ground N–S line at x=1 (`straight-rail{1,1}` d=0 sits right under `elevated-straight-rail{1,1}`): both placed, and they do not connect — the ground line stays its own 40-tile segment. The whole E–W line from `{-59,1}` to `{51,1}` is **one segment** of length 113.52 (ramps are slightly longer than 16 because of the slope).

Supports: `create_entity` builds elevated rails with **no** `rail-support`, and a train drove the 48 elevated tiles without any. `create_entity{name='rail-support', ...}` accepts almost any position (it does not check against the rails), so if supports are wanted for looks, put them on the rail centre line (e.g. `{x, 1}` d=4) and choose the spacing yourself.

```lua
local s, E, W = game.surfaces.railtest, defines.direction.east, defines.direction.west
for i = -60, -21 do s.create_entity{name='straight-rail', position={2*i+1, 1}, direction=E, force='player'} end
s.create_entity{name='rail-ramp', position={-32, 1}, direction=E, force='player'}
for i = -12, 11 do s.create_entity{name='elevated-straight-rail', position={2*i+1, 1}, direction=E, force='player'} end
s.create_entity{name='rail-ramp', position={32, 1}, direction=W, force='player'}
for i = 20, 60 do s.create_entity{name='straight-rail', position={2*i+1, 1}, direction=E, force='player'} end
```

## f) A train by script

Train stop next to an E–W rail at `{rx, 1}`:

| Stop for trains going | Position | Direction | `stop.connected_rail` |
|---|---|---|---|
| east | `{rx, ry + 2}` (south side) | `east` (4) | the rail at `{rx, ry}`, `connected_rail_direction` = 0 (front) |
| west | `{rx, ry - 2}` (north side) | `west` (12) | same rail, `connected_rail_direction` = 1 (back) |

(For N–S rails, by rotation: northbound stop on the east side `{rx+2, ry}` d=0, southbound on the west side `{rx-2, ry}` d=8 — not measured, only rotated.)

A locomotive and two wagons, all facing east, 7 tiles apart, **connect by themselves** when created in a row (`#loco.train.carriages == 3`, `front_stock` = the locomotive). Locomotive position `{-100,1}`, wagons `{-107,1}` and `{-114,1}`. Rolling stock reports `direction` 0 but `orientation` 0.25 (east).

```lua
local s = game.surfaces.railtest
local stop = s.create_entity{name='train-stop', position={101, 3}, direction=defines.direction.east, force='player'}
stop.backer_name = 'TOC test stop'
local loco = s.create_entity{name='locomotive', position={-100, 1}, direction=defines.direction.east, force='player'}
s.create_entity{name='cargo-wagon', position={-107, 1}, direction=defines.direction.east, force='player'}
s.create_entity{name='cargo-wagon', position={-114, 1}, direction=defines.direction.east, force='player'}
loco.get_fuel_inventory().insert{name='coal', count=50}
local train = loco.train
local rail = s.find_entities_filtered{name='elevated-straight-rail', position={11, 1}}[1]

-- 2.x API (LuaSchedule) — works:
local sch = train.get_schedule()
sch.add_record{rail=rail, temporary=true, wait_conditions={{type='time', ticks=60}}}
sch.add_record{station='TOC test stop', wait_conditions={{type='time', compare_type='or', ticks=25*60}}}

-- the old setter also still works in 2.1.25 (no error, 2 records):
train.schedule = {current=1, records={
  {rail=rail, temporary=true, wait_conditions={{type='time', compare_type='or', ticks=120}}},
  {station='TOC test stop', wait_conditions={{type='time', compare_type='or', ticks=1500}}},
}}

train.manual_mode = false
```

What the train did (states: 0 on_the_path, 2 no_path, 5 arrive_station, 6 wait_station, 8 manual_control):

- Driving to the **rail record** (on the elevated part): `on_the_path` → `arrive_station` → **`wait_station`** (yes, a rail record gives `wait_station`, for its 120 ticks, with `train.station == nil`). The train stopped with its **front** at the rail: locomotive centre x=8 for the rail at x=11. Then the temporary record is deleted, `schedule.current` stays 1 (now the station) and it drives on.
- At the **train stop** `{101,3}`: `wait_station`, `train.station.backer_name == 'TOC test stop'`, locomotive centre x=98 (3 tiles behind the stop).
- Up the ramp, over the elevated crossing and down again it ran at full speed; the flat crossing needs nothing.
- When the only record left is a temporary one and it is used up, the train goes to `manual_control` (8) and stops there.

## g) Locomotive with a void energy source

Accepted. A tiny test mod (base only, Factorio 2.1):

```lua
local l = table.deepcopy(data.raw['locomotive']['locomotive'])
l.name = 'toc-void-locomotive'
l.energy_source = {type = 'void'}
l.minable = nil
data:extend{l}
```

loads with no error; at runtime `prototypes.entity['toc-void-locomotive'].void_energy_source_prototype ~= nil` and `burner_prototype == nil`. With **no fuel at all**, given a temporary rail record 30 tiles ahead, it accelerated (speed 0.18 after 120 ticks), arrived, and went to `manual_control` once the record was used.

Note: `info.json` needs `"factorio_version": "2.1"`; with `"2.0"` the game refuses the mod (“Incompatible Factorio version (current: 2.1, required: 2.0)”).

## API notes and errors hit

- `game.active_mods` no longer exists → `script.active_mods`.
- `create_entity` snaps rail positions (see Basics) and **does not fail** for a signal or rail-support that is attached to nothing: check `#signal.get_connected_rails() > 0`.
- `rail.get_connected_rail{rail_direction=..., rail_connection_direction=...}` returns the next rail (plus its direction and connection) — the right tool to check a joint.
- `rail.get_rail_segment_end(rd)` returns the last rail of the segment and the direction; `rail.get_rail_segment_length()` the length in tiles.
- `train.has_path`, `train.path_end_rail`, `train.recalculate_path()` are handy to check a layout before ticking.
- A one-sided signal makes the line one-way: a train against it gets `no_path`, it does not drive through.
