-- Shared helpers: geometry, entity building, dormant/awake states, rendering, radio.
local layout = require("layout")
local MESSAGES = require("scripts.radio-messages")
local L2 = require("layout-act2")
local L3 = require("layout-act3")
local L4 = require("layout-act4")
-- the shared mod button row (Informatron and other mods), where the radio's button sits
local ok_mod_gui, mod_gui = pcall(require, "mod-gui")
if not ok_mod_gui then mod_gui = nil end

local lib = {}
lib.SURFACE = "toc-valley"
lib.layout = layout
lib.CAPSULE = {x = layout.capsule.x, y = layout.capsule.y}

function lib.find_ruin(id)
  for _, r in pairs(layout.ruins) do
    if r.id == id then return r end
  end
end

function lib.set(e, k, v)
  pcall(function() e[k] = v end)
end
local set = lib.set

function lib.dist(a, b)
  local ax, ay = a.x or a[1], a.y or a[2]
  local bx, by = b.x or b[1], b.y or b[2]
  return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

function lib.dist_seg(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local l2 = dx * dx + dy * dy
  local t = 0
  if l2 > 0 then t = ((px - ax) * dx + (py - ay) * dy) / l2 end
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local cx, cy = ax + t * dx, ay + t * dy
  return math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2)
end

function lib.dist_line(px, py, pts)
  local best = math.huge
  for i = 1, #pts - 1 do
    local d = lib.dist_seg(px, py, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2])
    if d < best then best = d end
  end
  return best
end

function lib.ruin_box(r, margin)
  margin = margin or 0
  return {
    left_top = {x = r.x - r.w / 2 - margin, y = r.y - r.h / 2 - margin},
    right_bottom = {x = r.x + r.w / 2 + margin, y = r.y + r.h / 2 + margin},
  }
end

function lib.in_box(px, py, b)
  return px >= b.left_top.x and px <= b.right_bottom.x and py >= b.left_top.y and py <= b.right_bottom.y
end

function lib.surface()
  return game.surfaces[lib.SURFACE]
end

---------------------------------------------------------------------------
-- Building ruin pieces
---------------------------------------------------------------------------
local DIR = defines.direction
lib.DIR = DIR
local OPPOSITE = {[DIR.north] = DIR.south, [DIR.south] = DIR.north, [DIR.east] = DIR.west, [DIR.west] = DIR.east}

function lib.dir_towards(from, to)
  local dx, dy = to.x - from.x, to.y - from.y
  if math.abs(dx) >= math.abs(dy) then
    return dx >= 0 and DIR.east or DIR.west
  end
  return dy >= 0 and DIR.south or DIR.north
end

function lib.make(surface, name, pos, dir, force)
  local ok, e = pcall(surface.create_entity, {name = name, position = pos, direction = dir or DIR.north,
    force = force or "player", raise_built = false})
  if ok and e and e.valid then return e end
  log("[the-old-company] could not place " .. name .. " at " .. (pos.x or pos[1]) .. "," .. (pos.y or pos[2]))
end

-- Burner inserter that picks up at `from` and drops at `to`, whatever the direction convention.
function lib.make_inserter(surface, pos, from, to)
  local e = lib.make(surface, "burner-inserter", pos, lib.dir_towards(pos, to))
  if not e then return end
  local ok, pick = pcall(function() return e.pickup_position end)
  if ok and pick and lib.dist(pick, from) > lib.dist(pick, to) then
    set(e, "direction", OPPOSITE[e.direction] or e.direction)
  end
  pcall(function() e.get_fuel_inventory().insert{name = "coal", count = 5} end)
  return e
end

function lib.fill_belt(belt, item, n)
  for line = 1, 2 do
    pcall(function()
      local tl = belt.get_transport_line(line)
      for _ = 1, (n or 4) do tl.insert_at_back({name = item or "coal", count = 1}) end
    end)
  end
end

function lib.connect_poles(a, b)
  if not (a and b) then return end
  pcall(function()
    local ca = a.get_wire_connector(defines.wire_connector_id.pole_copper, true)
    local cb = b.get_wire_connector(defines.wire_connector_id.pole_copper, true)
    ca.connect_to(cb, false)
  end)
end

-- Company pipes along an axis-aligned polyline of tile centres ({{x, y}, ...}), locked; returns them.
function lib.pipe_line(surface, pts, out)
  out = out or {}
  local function put(x, y)
    local e = lib.make(surface, "pipe", {x, y})
    if e then lib.lock(e); out[#out + 1] = e end
  end
  if #pts == 1 then put(pts[1][1], pts[1][2]) return out end
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local dx = b[1] > a[1] and 1 or (b[1] < a[1] and -1 or 0)
    local dy = b[2] > a[2] and 1 or (b[2] < a[2] and -1 or 0)
    local n = math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2]))
    for k = (i == 1 and 0 or 1), n do put(a[1] + dx * k, a[2] + dy * k) end
  end
  return out
end

function lib.lock(e)
  set(e, "operable", false); set(e, "minable_flag", false); set(e, "destructible", false)
end

function lib.water_main(surface, pos, name, mode, pct)
  local m = lib.make(surface, name or "toc-water-main", pos)
  if m then
    pcall(m.set_infinity_pipe_filter, {name = "water", percentage = pct or 1, mode = mode or "at-least"})
    lib.lock(m)
  end
  return m
end

-- keep_water: leave water tiles as they are (a village yard on a coast).
function lib.clear_floor(surface, box, tile, keep_water)
  for _, e in pairs(surface.find_entities_filtered{area = box, type = {"tree", "simple-entity", "resource", "fish"}}) do
    if e.valid then e.destroy() end
  end
  -- Worn paving: dense in the middle, broken up towards the edges, never a clean rectangle.
  local cx = (box.left_top.x + box.right_bottom.x) / 2
  local cy = (box.left_top.y + box.right_bottom.y) / 2
  local hx = math.max(1, (box.right_bottom.x - box.left_top.x) / 2)
  local hy = math.max(1, (box.right_bottom.y - box.left_top.y) / 2)
  local function hash(x, y)
    local h = (x * 73856093 + y * 19349663 + 1013904223) % 2147483647
    h = (h * 48271) % 2147483647
    return (h % 10007) / 10007
  end
  -- smooth value noise: bilinear between lattice points with a smoothstep,
  -- two octaves, so the worn patches have round, irregular edges
  local function vnoise(x, y, cell)
    local gx, gy = x / cell, y / cell
    local x0, y0 = math.floor(gx), math.floor(gy)
    local fx, fy = gx - x0, gy - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    local a = hash(x0, y0) + (hash(x0 + 1, y0) - hash(x0, y0)) * fx
    local b = hash(x0, y0 + 1) + (hash(x0 + 1, y0 + 1) - hash(x0, y0 + 1)) * fx
    return a + (b - a) * fy
  end
  local function blob(x, y)
    return vnoise(x, y, 7) * 0.65 + vnoise(x + 101, y + 57, 3) * 0.35
  end
  local floor = {}
  for x = math.floor(box.left_top.x), math.ceil(box.right_bottom.x) - 1 do
    for y = math.floor(box.left_top.y), math.ceil(box.right_bottom.y) - 1 do
      local d = math.max(math.abs(x + 0.5 - cx) / hx, math.abs(y + 0.5 - cy) / hy)
      local keep = 1.02 - d * 0.72
      local wet = false
      if keep_water then
        local t = surface.get_tile(x, y)
        local ok, w = pcall(function() return t.collides_with("water_tile") end)
        wet = ok and w or false
      end
      if blob(x, y) < keep and not wet then
        floor[#floor + 1] = {name = tile or "stone-path", position = {x, y}}
      end
    end
  end
  surface.set_tiles(floor, true, true, true)
end

-- Fuel helper for ruin burner inserters (the Company keeps them ticking).
function lib.refuel(entities)
  for _, e in pairs(entities or {}) do
    if e.valid and e.name == "burner-inserter" then
      pcall(function()
        local inv = e.get_fuel_inventory()
        if inv.get_item_count() < 2 then inv.insert{name = "coal", count = 5} end
      end)
    end
  end
end

-- Inventory contents as a list of {name, count, quality}, in 2.0 and 2.1.
function lib.contents(inv)
  local out = {}
  local ok, c = pcall(inv.get_contents)
  if not ok or not c then return out end
  for k, v in pairs(c) do
    if type(v) == "table" then
      out[#out + 1] = {name = v.name, count = v.count, quality = v.quality}
    else
      out[#out + 1] = {name = k, count = v}
    end
  end
  return out
end

function lib.count(inv)
  local ok, n = pcall(inv.get_item_count)
  return ok and n or 0
end

---------------------------------------------------------------------------
-- Dormant / stirring / awake
---------------------------------------------------------------------------
-- What a ruin piece says on hover while it sleeps or stirs (apuesta, 17 Dec 2026): its
-- status line adds what goes in or comes out (toc-hover.<key>). Never the missing piece.
local function note_of(e)
  local ok, id = pcall(function() return e.unit_number end)
  return ok and id and storage.hover_notes and storage.hover_notes[id]
end

local function status_label(e, base)
  local key = note_of(e)
  if key then return {"entity-status." .. base .. "-note", {"toc-hover." .. key}} end
  return {"entity-status." .. base}
end

function lib.sleep(e)
  set(e, "disabled_by_script", true)
  set(e, "operable", false)
  set(e, "minable_flag", false)
  set(e, "destructible", false)
  set(e, "rotatable", false)
  set(e, "custom_status", {diode = defines.entity_status_diode.red, label = status_label(e, "toc-dormant")})
end

function lib.stir(e)
  set(e, "disabled_by_script", false)
  set(e, "custom_status", {diode = defines.entity_status_diode.yellow, label = status_label(e, "toc-stirring")})
end

-- Give a ruin piece its hover note; a piece already asleep or stirring shows it at once.
function lib.hover_note(e, key)
  if not (e and e.valid) then return end
  local ok, id = pcall(function() return e.unit_number end)
  if not (ok and id) then return end
  storage.hover_notes = storage.hover_notes or {}
  storage.hover_notes[id] = key
  pcall(function()
    local cs = e.custom_status
    if not cs then return end
    local base = cs.diode == defines.entity_status_diode.yellow and "toc-stirring" or "toc-dormant"
    e.custom_status = {diode = cs.diode, label = status_label(e, base)}
  end)
end

-- The same, for whatever stands at pos (name: optional filter).
function lib.hover_note_at(surface, pos, key, name)
  local ok, found = pcall(surface.find_entities_filtered, {position = pos, name = name})
  if not ok then return end
  for _, e in pairs(found) do lib.hover_note(e, key) end
end

-- The marked gap of a ruin, as something to hover (name: "Missing piece, 3 × 3"). It
-- collides with nothing, so the missing piece is built right over it; gone when the ruin wakes.
function lib.gap_marker(surface, R, name, pos)
  if R.gap_entity and R.gap_entity.valid then return R.gap_entity end
  local e = lib.make(surface, name, pos)
  if e then lib.lock(e) end
  R.gap_entity = e
  return e
end

-- The buildings a player can make that craft `recipe`, as the game's own recipe tooltip lists them
-- ("Made in"): crafting machines whose categories take one of the recipe's. The Company's own
-- (toc-*) are left out. A list of entity names, sorted.
local function names_of(t)
  local out = {}
  for k, v in pairs(t or {}) do
    if type(k) == "number" then out[type(v) == "string" and v or v.name] = true else out[k] = true end
  end
  return out
end

function lib.machines_for(recipe)
  local rp = prototypes.recipe[recipe]
  if not rp then return {} end
  local want = {}
  local ok, cats = pcall(function() return rp.categories end)
  if ok and cats then want = names_of(cats) end
  if not next(want) then pcall(function() want[rp.category] = true end) end
  local out = {}
  for name, ep in pairs(prototypes.get_entity_filtered{{filter = "crafting-machine"}}) do
    if name:sub(1, 4) ~= "toc-" and ep.type ~= "character" then
      local placeable = false
      pcall(function() placeable = ep.items_to_place_this ~= nil and #ep.items_to_place_this > 0 end)
      if placeable and not ep.hidden then
        for c in pairs(names_of(ep.crafting_categories)) do
          if want[c] then out[#out + 1] = name break end
        end
      end
    end
  end
  table.sort(out)
  return out
end

-- A machine built in a gap that cannot make what the gap's piece made (v0.14.4, apuesta, 19 Dec
-- 2026, Claude, after blind rounds 10 and 12: a chemical plant in the pad's fuel gap). The gap
-- still never names its piece; the wrong machine, once there, says what the game's own recipe
-- tooltip says: which machines make the product (kind "item" or "fluid", what: its name).
-- True if `e` was the wrong machine.
function lib.gap_wrong(e, recipe, kind, what)
  if not (e and e.valid) then return false end
  local proto = (kind == "fluid" and prototypes.fluid or prototypes.item)[what]
  local product = {"", "[" .. kind .. "=" .. what .. "] ", proto and proto.localised_name or what}
  local can = true
  pcall(function()
    local cats = names_of(e.prototype.crafting_categories)
    local rp = prototypes.recipe[recipe]
    if not rp then return end
    local want = {}
    local ok, rc = pcall(function() return rp.categories end)
    if ok and rc then want = names_of(rc) end
    if not next(want) then pcall(function() want[rp.category] = true end) end
    can = false
    for c in pairs(want) do if cats[c] then can = true end end
  end)
  if can then return false end
  local list = {""}
  for i, n in ipairs(lib.machines_for(recipe)) do
    if i > 1 then list[#list + 1] = ", " end
    list[#list + 1] = {"", "[entity=" .. n .. "] ", prototypes.entity[n].localised_name}
    if #list > 16 then break end
  end
  local label = {"toc-hover.gap-wrong", product, list}
  set(e, "custom_status", {diode = defines.entity_status_diode.red, label = label})
  for _, p in pairs(game.connected_players) do
    if p.surface == e.surface and lib.dist(p.position, e.position) < 60 then
      pcall(p.create_local_flying_text, {text = label, position = e.position})
    end
  end
  return true, label
end

function lib.wake(e)
  set(e, "disabled_by_script", false)
  set(e, "operable", true)
  set(e, "destructible", true)
  set(e, "rotatable", true)
  set(e, "custom_status", nil)
end

function lib.ruin(id)
  storage.ruins = storage.ruins or {}
  storage.ruins[id] = storage.ruins[id] or {state = "dormant", entities = {}, feed = {}}
  return storage.ruins[id]
end

function lib.is_awake(id)
  return storage.ruins and storage.ruins[id] and storage.ruins[id].state == "awake"
end

---------------------------------------------------------------------------
-- Rendering (failures are ignored)
---------------------------------------------------------------------------
function lib.draw(fn, args)
  local ok, obj = pcall(rendering[fn], args)
  if ok then return obj end
end

function lib.destroy_render(obj)
  if obj then pcall(function() if obj.valid then obj.destroy() end end) end
end

---------------------------------------------------------------------------
-- Words in the world: Company signs (apuesta, 19 dic 2026, Claude; the idea of signs is Jorge's,
-- after the mod sign-post by Quezler; docs/arte.md «Texto en el mundo»)
---------------------------------------------------------------------------
-- Nothing floats loose. A name (a place, a halt, a street, a works) or a fixed Company notice is
-- lettered on a sign the player sees as an object: a Company board (a site, on the map too), a
-- plate (a small name or a notice) or a bronze plaque (a story clue: its title on it, the clue
-- on hover). The board is as wide as its words: the widths come from the locale, measured with
-- the game's font (scripts/sign_widths.lua, tools/signs/widths.py).
--
-- The lettering (lib.world_text) sits on the sign's face: the game's own outlined lettering,
-- parchment, shown with Alt and without (0.15.1), world-sized (the size of the game's train stop
-- names at zoom 1 on a plate, a little larger on a board). The panel's own Alt caption is off: a
-- few pixels at any zoom.
--
-- Signs carry names and fixed notices only: never a number, a count, a timer or on/off. A state
-- (a gate shut, a works broken, a control lit) is on the sign's hover (opts.state); readings go
-- to their instrument (a dial, a lamp, a bar), the hover, the goals window or the Ledger.
--
-- A display panel's text is a plain string, not a translatable one, so for the hover title and
-- the map the game is asked to translate each name for the first player (request_translation).
-- The lettering is a LocalisedString: each player reads it in their own language.
local SIGN_LIST = require("scripts.signs")
local WIDTHS = require("scripts.sign_widths")
lib.SIGNS = SIGN_LIST.styles

local function sign_key(text)
  if type(text) == "table" then return serpent.line(text) end
  return tostring(text)
end
lib.sign_key = sign_key

local function sign_style(text, key)
  if key then return lib.SIGNS[key] or {} end
  return type(text) == "table" and type(text[1]) == "string" and lib.SIGNS[text[1]] or {}
end

local function valid_icon(icon)
  if type(icon) ~= "table" or not icon.name then return nil end
  local kind = icon.type or "item"
  local ok, there = pcall(function()
    if kind == "virtual" then return prototypes.virtual_signal[icon.name] ~= nil end
    if kind == "fluid" then return prototypes.fluid[icon.name] ~= nil end
    if kind == "entity" then return prototypes.entity[icon.name] ~= nil end
    return prototypes.item[icon.name] ~= nil
  end)
  if ok and there then return {type = kind, name = icon.name} end
end

-- the player who translates the signs: the first one connected, kept while connected
local function translator()
  local i = storage.sign_player
  local p = i and game.get_player(i)
  if p and p.connected then return p end
  for _, q in pairs(game.connected_players) do
    storage.sign_player = q.index
    return q
  end
end

function lib.sign_translate(text)
  local key = sign_key(text)
  storage.sign_asked = storage.sign_asked or {}
  if storage.sign_asked[key] then return end
  local p = translator()
  if not p then return end
  local ok, id = pcall(p.request_translation, text)
  if ok and id then
    storage.sign_asked[key] = true
    storage.sign_req = storage.sign_req or {}
    storage.sign_req[p.index .. ":" .. id] = key
  end
end

-- The house style for words in the world (the only one): the game's outlined lettering
-- (default-game, as its own Alt-mode labels), parchment, never on the map. Always shown, Alt or
-- not (apuesta, 20 dic 2026, Claude, after Jorge: «los textos de las señales se ven solo con el
-- alt»): the words are painted on a sign's face, part of the board as its enamel is, so a board
-- without Alt is not a blank board. Icons and checks over things stay Alt-only (docs/arte.md).
-- target: a position or {entity = e, offset = ...}. args: scale (1), players, time_to_live,
-- vertical_alignment.
lib.LETTER = {0.85, 0.8, 0.7, 1}
function lib.world_text(surface, text, target, args)
  args = args or {}
  return lib.draw("draw_text", {text = text, surface = surface, target = target, color = args.color or lib.LETTER,
    scale = args.scale or 1, font = "default-game", only_in_alt_mode = false, alignment = "center",
    vertical_alignment = args.vertical_alignment or "bottom", players = args.players, time_to_live = args.time_to_live})
end

-- How wide a text is, in tiles at lettering scale 1: a string as the players read it (each
-- letter's advance in the game's font), a LocalisedString the wider of English and Spanish.
local CHARS = WIDTHS.chars or {}
function lib.text_width(text)
  if type(text) == "string" then
    local w = 0
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do w = w + (CHARS[ch] or 0.27) end
    return w
  end
  if type(text) ~= "table" then return 1 end
  local w = 0
  local key = text[1]
  if type(key) == "string" and key ~= "" then w = WIDTHS[key] or 2.5 end
  for i = 2, #text do w = w + lib.text_width(text[i]) end
  return w
end

-- The three kinds of sign: the face (its centre's height above the foot, in tiles; the sign's
-- widths), the room an icon takes on the face's left (its cream roundel) and the side margins.
-- One lettering size on every sign (fourth pass, 19 dic 2026, Claude: a board's letters and a
-- plate's side by side were two sizes; at zoom 0.5 the plate's were 4 px): lib.LETTER_SCALE, the
-- size at which a name still reads at zoom 0.5 (capitals about 7 px). The game's font is hinted wider at
-- small sizes, so a sign is measured with LETTER_ROOM more than the words take at zoom 1.
lib.LETTER_SCALE = 1.25
lib.LETTER_ROOM = 1.1
lib.SIGN_KINDS = {
  board = {face = 1.0, min = 3, max = 10, icon = 0.8, margin = 0.85, height = 1.6},
  plate = {face = 0.7, min = 2, max = 10, icon = 0.75, margin = 0.7, height = 1.25},
  plaque = {face = 0.7, min = 2, max = 10, icon = 0, margin = 0.75, height = 1.25},
}

-- Which entity a sign is, how wide, where its words go on the face and at what scale.
local function sign_layout_of(kind, text, has_icon)
  local K = lib.SIGN_KINDS[kind] or lib.SIGN_KINDS.plate
  has_icon = has_icon and K.icon > 0
  local icon = has_icon and K.icon or 0
  -- the name as the players read it once the game has translated it, else the wider language
  local tr = storage.sign_tr and storage.sign_tr[sign_key(text)]
  local tw = lib.text_width(tr or text) * lib.LETTER_ROOM
  local scale = lib.LETTER_SCALE
  local need = tw * scale + K.margin + icon
  local w = math.max(K.min, math.min(K.max, math.ceil(need - 0.05)))
  if need > w then scale = math.max(0.8, (w - K.margin - icon) / math.max(tw, 0.1)) end
  local name = "toc-sign-" .. kind .. "-" .. w .. (has_icon and "-i" or "")
  return {name = name, w = w, dx = icon / 2, dy = -K.face, scale = scale, align = "middle"}
end
lib.sign_layout = sign_layout_of

-- the hover line: the name, with the sign's state when it has one; a plaque's clue
local function hover_of(s)
  if s.hover then return s.hover end
  if s.state then return {"toc-sign.state", s.text, s.state} end
  return s.text
end

local function paint(s)
  local e = s.entity
  if not (e and e.valid) then return end
  local L = s.layout
  lib.destroy_render(s.letters)
  s.letters = lib.world_text(e.surface, s.text, {entity = e, offset = {L.dx, L.dy}},
    {scale = L.scale, vertical_alignment = L.align})
end

local function write_sign(s)
  local e = s.entity
  if not (e and e.valid) then return end
  set(e, "custom_status", {diode = s.state_diode or defines.entity_status_diode.green, label = hover_of(s)})
  set(e, "display_panel_always_show", false)
  paint(s)
  local tr = storage.sign_tr and storage.sign_tr[s.key]
  if tr then set(e, "display_panel_text", tr) else lib.sign_translate(s.text) end
end

-- Where a sign of w tiles stands near (x, y): its whole footprint on dry land, clear of rails,
-- buildings and other signs (trees and rocks under it are cleared, as the Company would), the
-- nearest such spot up to 14 tiles away; else where it was asked.
local CLEARABLE = {tree = true, corpse = true, ["item-entity"] = true,
  character = true, resource = true, fish = true, ["character-corpse"] = true}
local function blocked(surface, area)
  local ok, w = pcall(function()
    for x = area[1][1] + 0.25, area[2][1], 0.5 do
      for y = area[1][2] + 0.25, area[2][2], 0.5 do
        local t = surface.get_tile(x, y)
        if not t.valid or t.collides_with("water_tile") or t.name == "out-of-map" then return true end
      end
    end
    for _, e in pairs(surface.find_entities_filtered{area = area}) do
      if e.valid and (e.name:find("^toc%-sign") or e.name:find("^toc%-record%-plate")) then return true end
      if e.valid and not CLEARABLE[e.type] and not (e.type == "simple-entity" and e.name:find("rock")) then
        local mask = e.prototype.collision_mask
        local any = false
        for _ in pairs(mask and mask.layers or {}) do any = true break end
        if any then return true end
      end
    end
    return false
  end)
  return not ok or w
end
local function footprint(x, y, w, h)
  return {{x - w / 2, y - h}, {x + w / 2, y + 0.3}}
end
local function chunks_made(surface, pos)
  for dx = -1, 1 do
    for dy = -1, 1 do
      if not surface.is_chunk_generated({math.floor(pos[1] / 32) + dx, math.floor(pos[2] / 32) + dy}) then
        return false
      end
    end
  end
  return true
end
local function find_spot(surface, x, y, w, h)
  if not blocked(surface, footprint(x, y, w, h)) then return x, y, true end
  -- the nearest free spot up to 14 tiles away, then (a site in open water) every other tile up
  -- to 30: the nearest bank
  for r = 1, 30 do
    local best
    local step = r <= 14 and 1 or 2
    for dx = -r, r, step do
      for dy = -r, r, step do
        if math.max(math.abs(dx), math.abs(dy)) == r then
          local d = dx * dx + dy * dy
          if (not best or d < best[3]) and not blocked(surface, footprint(x + dx, y + dy, w, h)) then
            best = {x + dx, y + dy, d}
          end
        end
      end
    end
    if best then return best[1], best[2], true end
  end
  return x, y, false
end
-- the ground under it, and the trees that would hide it from the south (a tree's crown stands
-- two tiles over its foot)
local function clear_under(surface, x, y, w, h)
  local area = footprint(x, y, w, h)
  pcall(function()
    for _, e in pairs(surface.find_entities_filtered{area = area, type = "simple-entity"}) do
      if e.valid and e.name:find("rock") then e.destroy() end
    end
    for _, e in pairs(surface.find_entities_filtered{type = "tree",
        area = {{x - w / 2 - 1, y - h - 0.5}, {x + w / 2 + 1, y + 3.5}}}) do
      if e.valid then e.destroy() end
    end
    surface.destroy_decoratives{area = area}
  end)
end

local function put_up(surface, s)
  local K = lib.SIGN_KINDS[s.kind] or lib.SIGN_KINDS.plate
  s.layout = sign_layout_of(s.kind, s.text, s.icon ~= nil)
  local x, y, found = find_spot(surface, s.pos[1], s.pos[2], s.layout.w, K.height)
  -- a spot whose ground is not made yet (an old save loading, far from where anyone went) has no
  -- tiles to tell land from water: it goes up where asked, and is put up again once the ground
  -- around it is made (lib.signs_chunk)
  s.pending = (not found and not chunks_made(surface, s.pos)) or nil
  clear_under(surface, x, y, s.layout.w, K.height)
  local e = lib.make(surface, s.layout.name, {x, y}, nil, "player")
  if not e then return end
  lib.lock(e)
  set(e, "rotatable", false)
  set(e, "display_panel_show_in_chart", s.chart and true or false)
  if s.icon then set(e, "display_panel_icon", s.icon) end
  s.entity = e
  write_sign(s)
  return e
end

-- A chunk was made: the signs waiting for their ground go up again where it is dry.
function lib.signs_chunk(event)
  local any = false
  for _, s in pairs(storage.signs or {}) do if s.pending then any = true break end end
  if not any then return end
  local a = event.area
  for _, s in pairs(storage.signs or {}) do
    local e = s.entity
    if s.pending and e and e.valid and e.surface == event.surface
        and s.pos[1] > a.left_top.x - 48 and s.pos[1] < a.right_bottom.x + 48
        and s.pos[2] > a.left_top.y - 48 and s.pos[2] < a.right_bottom.y + 48
        and chunks_made(e.surface, s.pos) then
      local surface = e.surface
      lib.destroy_render(s.letters)
      e.destroy()
      put_up(surface, s)
      s.pending = nil
    end
  end
end

-- Put up (or find) the sign for `text` near pos. opts: id (default: the text and the spot),
-- style (the key in lib.SIGNS for its look, default text[1]), icon (SignalID), chart (on the
-- map), kind (board, plate, plaque; default: board for a site on the map, else plate), state
-- (a LocalisedString for the hover: "Number One gate: shut"), hover (a plaque's clue).
-- Called again with the same id, other words make it a new sign; other state just rewrites the
-- hover. Returns the entity.
function lib.sign(surface, text, pos, opts)
  opts = opts or {}
  local style = sign_style(text, opts.style)
  local x, y = pos.x or pos[1], pos.y or pos[2]
  -- a story clue: a plaque with its title, the clue on hover
  if style.title and not opts.hover then
    local o = {}
    for k, v in pairs(opts) do o[k] = v end
    o.hover, o.kind, o.icon = text, "plaque", nil
    o.id = o.id or string.format("%s@%s:%d,%d", sign_key(text), surface and surface.name or "?",
      math.floor(x * 2 + 0.5), math.floor(y * 2 + 0.5))
    return lib.sign(surface, style.title, pos, o)
  end
  -- by what it says and where (to half a tile: a position read back from the game is rounded)
  local id = opts.id or string.format("%s@%s:%d,%d", sign_key(text), surface and surface.name or "?",
    math.floor(x * 2 + 0.5), math.floor(y * 2 + 0.5))
  -- a site whose spot is all water names itself from the shore instead (signs.lua: at)
  local at = opts.at or style.at
  if at then pos = {at.x, at.y}; x, y = at.x, at.y end
  storage.signs = storage.signs or {}
  local s = storage.signs[id]
  if s and s.entity and s.entity.valid then
    if s.key ~= sign_key(text) then
      lib.unsign(id)
      return lib.sign(surface or s.entity.surface, text, s.pos or pos, opts)
    end
    if opts.state ~= nil and sign_key(opts.state) ~= sign_key(s.state) then
      s.state = opts.state
      write_sign(s)
    end
    return s.entity
  end
  if not surface then return end
  local chart = opts.chart
  if chart == nil then chart = style.chart end
  local kind = opts.kind or style.kind or (chart and "board" or "plate")
  s = {text = text, key = sign_key(text), chart = chart and true or false, kind = kind, pos = {x, y},
    icon = valid_icon(opts.icon or style.icon), state = opts.state, hover = opts.hover or style.hover}
  storage.signs[id] = s
  if not put_up(surface, s) then storage.signs[id] = nil return end
  return s.entity
end

-- A sign's state on its hover (nil: none). By its id.
function lib.sign_state(id, state)
  local s = storage.signs and storage.signs[id]
  if not s then return end
  s.state = state
  write_sign(s)
end

-- Signs by their id, or every sign that says `text` (a table).
local function signs_of(id)
  local out = {}
  if type(id) == "table" then
    local key = sign_key(id)
    for k, s in pairs(storage.signs or {}) do if s.key == key then out[#out + 1] = k end end
  elseif storage.signs and storage.signs[id] then
    out[1] = id
  end
  return out
end

-- Take a sign down (by its id or its text); its lettering goes with it.
function lib.unsign(id)
  for _, k in pairs(signs_of(id)) do
    local s = storage.signs[k]
    lib.destroy_render(s.letters)
    if s.entity and s.entity.valid then s.entity.destroy() end
    storage.signs[k] = nil
  end
end

-- Change what a sign says (by its id or its old text): a new sign, sized for the new words.
function lib.resign(id, text)
  for _, k in pairs(signs_of(id)) do
    local s = storage.signs[k]
    if s.entity and s.entity.valid and s.key ~= sign_key(text) then
      local surface = s.entity.surface
      local opts = {id = k, chart = s.chart, kind = s.kind, icon = s.icon, state = s.state, hover = s.hover}
      lib.unsign(k)
      lib.sign(surface, text, s.pos, opts)
    end
  end
end

function lib.on_string_translated(event)
  local req = storage.sign_req
  local k = req and (event.player_index .. ":" .. tostring(event.id))
  local key = k and req[k]
  if not key then return end
  req[k] = nil
  if storage.sign_asked then storage.sign_asked[key] = nil end
  if not event.translated then return end
  storage.sign_tr = storage.sign_tr or {}
  storage.sign_tr[key] = event.result
  for _, s in pairs(storage.signs or {}) do
    if s.key == key and s.entity and s.entity.valid then
      -- sized for the words as they read now: a board too wide or too narrow is put up again
      local L = sign_layout_of(s.kind, s.text, s.icon ~= nil)
      if s.layout and L.name ~= s.layout.name then
        local surface = s.entity.surface
        lib.destroy_render(s.letters)
        s.entity.destroy()
        put_up(surface, s)
      elseif s.layout and math.abs(L.scale - s.layout.scale) > 0.01 then
        s.layout = L
        paint(s)
      end
      if s.entity and s.entity.valid then set(s.entity, "display_panel_text", event.result) end
    end
  end
end

-- A player joined: signs still without words ask again (the one who asked may have left).
function lib.signs_joined()
  storage.sign_asked = nil
  storage.sign_req = nil
  for _, s in pairs(storage.signs or {}) do
    if not (storage.sign_tr and storage.sign_tr[s.key]) then lib.sign_translate(s.text) end
  end
end

-- A sign the Company's own track was laid across later (a works rebuilt by the villages lays its
-- rails over the ground it stood on: a sign collides with nothing) goes up again at the nearest
-- free spot. After a works is rebuilt and on every mod update. Returns how many moved.
local RAILS = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "legacy-straight-rail",
  "legacy-curved-rail", "rail-ramp", "elevated-straight-rail"}
function lib.signs_off_rails()
  local moved = 0
  for _, s in pairs(storage.signs or {}) do
    local e = s.entity
    if e and e.valid and s.layout then
      local K = lib.SIGN_KINDS[s.kind] or lib.SIGN_KINDS.plate
      local area = footprint(e.position.x, e.position.y, s.layout.w, K.height)
      local ok, n = pcall(e.surface.count_entities_filtered, {area = area, type = RAILS})
      if ok and n > 0 then
        local surface = e.surface
        lib.destroy_render(s.letters)
        e.destroy()
        put_up(surface, s)
        moved = moved + 1
      end
    end
  end
  return moved
end

-- Every sign lettered and set as this version wants (a mod update: idempotent). A sign whose
-- entity is gone leaves the list with its lettering.
function lib.signs_refresh()
  for k, s in pairs(storage.signs or {}) do
    -- the icon and the note on hover as this version's list has them (a plaque has no icon)
    local st = sign_style(s.text)
    if s.kind == "plaque" then s.icon = nil
    elseif st.icon then s.icon = valid_icon(st.icon) or s.icon end
    if st.hover and not s.hover then s.hover = st.hover end
    local L = s.entity and s.entity.valid and sign_layout_of(s.kind, s.text, s.icon ~= nil)
    if L and not (s.layout and s.layout.name == L.name and s.entity.name == L.name) then
      -- a sign this version draws otherwise (another width, the icon's roundel, the plaque on two
      -- posts): put up again where it stood
      local surface = s.entity.surface
      lib.destroy_render(s.letters)
      s.entity.destroy()
      put_up(surface, s)
    elseif s.entity and s.entity.valid and s.layout then
      s.layout = L
      write_sign(s)
    elseif not (s.entity and s.entity.valid) then
      lib.destroy_render(s.letters)
      storage.signs[k] = nil
    end
  end
  lib.signs_off_rails()
end

-- Saves from the first cut of the signs (0.14.5 before this pass, world_text 1): 1-tile plates
-- (toc-sign) with the name painted far wider than the plate, and some carrying a reading or a
-- state. Each sign is taken down and put up again as a board, a plate or a plaque, sized for its
-- words; one whose words were a reading or a state of the plate is gone or keeps only its name
-- (SIGN_LIST.v2). Returns how many came down and how many went up.
function lib.migrate_signs()
  local down, up = 0, 0
  local old = storage.signs or {}
  storage.signs = {}
  for id, s in pairs(old) do
    lib.destroy_render(s.letters)
    local e = s.entity
    local surface = e and e.valid and e.surface
    local pos = s.pos or (e and e.valid and {e.position.x, e.position.y})
    if e and e.valid then e.destroy() end
    down = down + 1
    local text = s.text
    local key = type(text) == "table" and type(text[1]) == "string" and text[1]
    local f = key and SIGN_LIST.v2[key]
    local new, opts
    if s.readout then
      new = nil
    elseif f then
      new, opts = f(text)
    elseif key and lib.SIGNS[key] then
      new, opts = text, {state = s.state}
    end
    if new and surface and pos then
      opts = opts or {}
      if not id:find("@") then opts.id = opts.id or id end
      if lib.sign(surface, new, pos, opts) then up = up + 1 end
    end
  end
  return down, up
end

---------------------------------------------------------------------------
-- The Company's instruments and fittings (fourth pass, 19 dic 2026, Claude; docs/arte.md «Texto
-- en el mundo»): drawn objects, Blender blockouts (art/blender/props.py), where there were flat
-- shapes (a black square for a shaft, a dark rectangle with coloured bars for a lever frame, a dot
-- for a lamp, a white outline for a ruin's gap, a vector ship), which read as a debug overlay.
---------------------------------------------------------------------------
local PROPS = require("prototypes.props_list")
lib.PROPS = PROPS

-- A prop's sprite with its feet at pos. args: layer (render layer, "object"), tint, scale.
function lib.prop(surface, name, pos, args)
  args = args or {}
  return lib.draw("draw_sprite", {sprite = "toc-prop-" .. name, surface = surface, target = pos,
    render_layer = args.layer or "object", tint = args.tint, x_scale = args.scale or 1, y_scale = args.scale or 1})
end

-- A signal lamp on its post, feet at pos: its glass lit in `color` (nil: out, the bare dark glass),
-- with a little light round it. Returns the render objects (a list).
function lib.lamp(surface, pos, color)
  pos = {pos.x or pos[1], pos.y or pos[2]}
  local out = {}
  local function add(o) if o then out[#out + 1] = o end end
  add(lib.prop(surface, "lamp", pos))
  if color then
    local d = PROPS.lamp.lens
    local at = {pos[1] + d[1], pos[2] + d[2]}
    add(lib.lamp_glass(surface, at, color, 0.4))
    add(lib.draw("draw_light", {sprite = "utility/light_small", surface = surface, target = at, scale = 0.5,
      intensity = 0.6, color = color}))
  end
  return out
end

-- A lamp's lit glass at `at` (a lens `size` tiles across): the glow sprite, tinted.
function lib.lamp_glass(surface, at, color, size)
  return lib.draw("draw_sprite", {sprite = "toc-prop-glow", surface = surface, target = at, tint = color,
    x_scale = size, y_scale = size, render_layer = "higher-object-under"})
end

-- Where a missing piece of a ruin goes (its gap): the concrete kerb and anchor bolts of what stood
-- there, on the ground (it was a white outline; fourth pass). w x h tiles: 3 x 3 or 2 x 1.
function lib.footing(surface, pos, w, h)
  local name = (w == 2 and h == 1) and "footing-2x1" or "footing-3x3"
  return lib.prop(surface, name, {pos.x or pos[1], pos.y or pos[2]}, {layer = "floor"})
end

-- A Company ship alongside (the collier at the staithe, the tanker at the quay), drawn in the box b
-- (its bow north): a rendered hull, deck, holds, bridge and funnel (fourth pass; it was a vector
-- shape, a debug overlay), and since the fifth pass (0.14.7) the foam lapping round it at the
-- waterline, its own sprite under the ship. opts.style: "collier" or "tanker" (by default, the
-- box's width). Returns the render objects (a list: the foam, the ship, and the collier's rigging).
function lib.ship(surface, b, opts)
  opts = opts or {}
  local x1, y1, x2, y2 = b.left_top.x, b.left_top.y, b.right_bottom.x, b.right_bottom.y
  local style = opts.style or ((x2 - x1) >= 10 and "collier" or "tanker")
  local at = {(x1 + x2) / 2, (y1 + y2) / 2}
  local out = {}
  if PROPS["ship-" .. style .. "-wake"] then
    out[#out + 1] = lib.prop(surface, "ship-" .. style .. "-wake", at, {layer = "floor"})
  end
  out[#out + 1] = lib.prop(surface, "ship-" .. style, at, {layer = "lower-object"})
  -- the collier's masts and derricks over the ore in its holds (a layer above it; sixth pass)
  if PROPS["ship-" .. style .. "-rig"] then
    out[#out + 1] = lib.prop(surface, "ship-" .. style .. "-rig", at, {layer = "lower-object-overlay"})
  end
  return out
end

-- Saves from before the fifth pass of the ships (storage.ships_art < 2): the collier was 16 tiles
-- wide (it is 10 now, alongside the staithe's pier) and neither ship had its foam. Each module
-- draws its ship again where one is alongside (control.lua calls them); here, any ship sprite left
-- over from an older drawing goes, and the ore in a collier's holds. Returns how many went.
function lib.clear_ships()
  local ok, objs = pcall(rendering.get_all_objects, script.mod_name)
  if not ok then return 0 end
  local gone = 0
  for _, o in pairs(objs) do
    if o.valid and o.type == "sprite" then
      local sp = o.sprite
      if type(sp) == "string" and (sp:find("^toc%-prop%-ship%-") or sp == "toc-prop-ore-hold") then
        o.destroy(); gone = gone + 1
      end
    end
  end
  return gone
end

-- Saves from before the fourth pass (world_text < 3): a ruin's gap had a white outline (its
-- footing now) and the Maestro shaft a black square (its mouth now, act2/maestro.lua). The other
-- flat shapes are each module's own and go when it draws its prop (control.lua calls them).
-- Returns how many shapes went.
local function corner(t)
  if type(t) ~= "table" then return nil end
  local p = t.position or t
  return p and (p.x or p[1]) and {p.x or p[1], p.y or p[2]} or nil
end
function lib.migrate_props()
  local ok, objs = pcall(rendering.get_all_objects, script.mod_name)
  if not ok then return 0 end
  local gone, footing = 0, {}
  for _, o in pairs(objs) do
    if o.valid and o.type == "rectangle" then
      local c = o.color or {}
      local r, g, b = c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0
      local a, z = corner(o.left_top), corner(o.right_bottom)
      if not o.filled and math.abs(r - 0.75) < 0.02 and math.abs(g - 0.75) < 0.02 and a and z then
        local w, h = math.floor(z[1] - a[1] + 0.5), math.floor(z[2] - a[2] + 0.5)
        footing[o.id] = lib.footing(o.surface, {(a[1] + z[1]) / 2, (a[2] + z[2]) / 2}, w, h)
        o.destroy()
        gone = gone + 1
      elseif o.filled and r < 0.05 and g < 0.05 and b < 0.06 then
        o.destroy()                                   -- the shaft's black square
        gone = gone + 1
      end
    end
  end
  for _, R in pairs(storage.ruins or {}) do
    local m = type(R) == "table" and R.gap_mark
    if m then
      local ok2, id = pcall(function() return m.id end)
      if ok2 and id and footing[id] then R.gap_mark = footing[id]
      elseif not (ok2 and m.valid) then R.gap_mark = nil end
    end
  end
  return gone
end

-- Saves from before 0.14.5 had words drawn in the air (rendering.draw_text, and a copy on the
-- map): every one of them goes. The names come back as signs where they stood, by the key of
-- their text: lib.SIGN_MIGRATE[key](text) gives the sign's text (or nil: gone for good).
lib.SIGN_MIGRATE = SIGN_LIST.migrate

function lib.migrate_world_text()
  local ok, objs = pcall(rendering.get_all_objects, script.mod_name)
  if not ok then return 0, 0 end
  local gone, signs = 0, 0
  for _, o in pairs(objs) do
    local t0 = o.valid and o.type == "text" and o.target
    local painted = t0 and t0.entity and t0.entity.valid and t0.entity.name:find("^toc%-sign") ~= nil
    if o.valid and o.type == "text" and not painted then
      if o.render_mode ~= "chart" then
        local text = o.text
        local key = type(text) == "table" and type(text[1]) == "string" and text[1]
        local f = key and (lib.SIGN_MIGRATE[key] or (lib.SIGNS[key] and function(x) return x end))
        local t = o.target
        local pos = t and t.position
        if f and pos then
          local new, opts = f(text)
          if new then
            if lib.sign(o.surface, new, {pos.x, pos.y}, opts) then signs = signs + 1 end
          end
        end
      end
      o.destroy()
      gone = gone + 1
    end
  end
  return gone, signs
end

-- Saves from before 0.15.1 (storage.letters_always < 1): the lettering on signs and boards was
-- Alt-only, and a render object keeps the flag it was drawn with. Every word of ours in the world
-- (only lettering on a face is drawn as text there; the map's names are chart text) is shown always.
-- Returns how many changed.
lib.LETTERS_ALWAYS = 1
function lib.letters_always()
  local ok, objs = pcall(rendering.get_all_objects, script.mod_name)
  if not ok then return 0 end
  local n = 0
  for _, o in pairs(objs) do
    if o.valid and o.type == "text" and o.render_mode ~= "chart" and o.only_in_alt_mode then
      o.only_in_alt_mode = false
      n = n + 1
    end
  end
  return n
end

-- Dormant ruins used to sit under a dark rectangle; its hard edges looked wrong
-- next to the worn paving, so a dormant ruin is no longer dimmed.
function lib.dim(surface, box)
  return nil
end

---------------------------------------------------------------------------
-- Sound and radio
---------------------------------------------------------------------------
function lib.sound(player, candidates)
  for _, path in pairs(candidates) do
    local ok, valid = pcall(helpers.is_valid_sound_path, path)
    if ok and valid then
      pcall(player.play_sound, {path = path})
      return
    end
  end
end

function lib.siren()
  for _, player in pairs(game.connected_players) do
    lib.sound(player, {"utility/research_completed", "utility/game_won"})
  end
end

-- Every chat line the mod prints goes through here. on_print is set only in the
-- "blind-play" test scenario (control.lua), to tell its blind player what the chat says.
function lib.print(player, msg)
  player.print(msg)
  if lib.on_print then pcall(lib.on_print, player, msg) end
end

local function add_el(parent, spec)
  local ok, el = pcall(parent.add, spec)
  if ok then return el end
  spec.style = nil
  return parent.add(spec)
end
lib.add_el = add_el

-- The player's screen in GUI units (style sizes are in those; display_resolution and a frame's
-- location are in pixels, display_scale is the UI scale). During on_player_created the game
-- reports 1920x1080 at 100% for every screen, so whatever is sized from this then must be
-- sized again later (valley_map.first waits for the real screen; since 0.15.2).
function lib.screen_size(player)
  local res, scale = player.display_resolution, player.display_scale
  if not (scale and scale > 0) then scale = 1 end
  return res.width / scale, res.height / scale, scale
end

-- A picture of native size w0 x h0, made to fit the screen: at most fw of its width and fh of
-- its height, less the window's own chrome {w, h} around it, and never bigger than native.
function lib.fit_size(player, w0, h0, fw, fh, chrome)
  local sw, sh = lib.screen_size(player)
  chrome = chrome or {w = 0, h = 0}
  local k = math.min(1, math.min(sw * fw, sw - chrome.w) / w0, math.min(sh * fh, sh - chrome.h) / h0)
  k = math.max(k, 0.2)
  return math.floor(w0 * k), math.floor(h0 * k)
end

-- A location {x, y} in pixels moved so a window of about w x h GUI units stays on the screen,
-- with a margin; for windows placed by hand beside the centre (the furnace decision, the works).
function lib.on_screen(player, x, y, w, h, margin)
  local res = player.display_resolution
  local _, _, scale = lib.screen_size(player)
  local m = (margin or 12) * scale
  x = math.min(x, res.width - w * scale - m)
  y = math.min(y, res.height - h * scale - m)
  return {x = math.floor(math.max(m, x)), y = math.floor(math.max(m, y))}
end

-- The radio's header: "RELAY 7 · recording" until m28, then "RELAY 7 · LIVE" with a red dot,
-- and never back (act III's turn, docs/acto3.md).
function lib.radio_title()
  -- aboard Upcast (the epilogue, v0.13.0): "RELAY 7 · LIVE · Upcast Station"
  if storage.radio and storage.radio.where == "upcast" then return {"toc-ui.radio-title-upcast"} end
  -- Morwen gone down to Saint Orrin ("Give it to the villages", v0.13.1)
  if storage.radio and storage.radio.where == "orrin" then return {"toc-ui.radio-title-orrin"} end
  if storage.radio and storage.radio.live then return {"toc-ui.radio-title-live"} end
  return {"toc-ui.radio-title"}
end

-- Where Morwen speaks from, once it is said (the epilogue: "upcast"); the open windows' headers too.
function lib.set_where(where)
  local R = storage.radio
  if not R then return end
  R.live = true
  R.where = where
  for _, player in pairs(game.players) do
    local f = player.gui.screen.toc_radio
    if f and f.valid and f.head and f.head.ch then pcall(function() f.head.ch.caption = lib.radio_title() end) end
  end
end

function lib.set_live()
  local R = storage.radio
  if not R then return end
  R.live = true
  for _, player in pairs(game.players) do
    local f = player.gui.screen.toc_radio
    if f and f.valid and f.head and f.head.ch then pcall(function() f.head.ch.caption = lib.radio_title() end) end
    local flow = mod_gui and mod_gui.get_button_flow(player) or player.gui.top
    local b = flow and flow.toc_radio_toggle
    if b and b.valid then pcall(function() b.sprite = "toc-relay-radio-live" end) end
  end
end

function lib.radio_frame(player)
  local screen = player.gui.screen
  local f = screen.toc_radio
  local was_visible
  if f and f.valid then
    if f.inner and f.inner.hhead and f.inner.card and f.head.toc_radio_map and f.head.toc_radio_ledger then return f end
    -- A window from an older version of the mod (saved in the game): rebuild it.
    was_visible = f.visible
    f.destroy()
  end
  f = add_el(screen, {type = "frame", name = "toc_radio", direction = "vertical"})
  local head = add_el(f, {type = "flow", name = "head", direction = "horizontal"})
  add_el(head, {type = "label", name = "ch", caption = lib.radio_title(), style = "frame_title"})
  local drag = add_el(head, {type = "empty-widget", name = "drag", style = "draggable_space_header"})
  pcall(function()
    drag.style.horizontally_stretchable = true
    drag.style.height = 24
    drag.style.minimal_width = 24
    drag.drag_target = f
  end)
  local hb = add_el(head, {type = "button", name = "toc_radio_history", caption = {"toc-ui.radio-log"},
    tooltip = {"toc-ui.radio-log-tooltip"}})
  pcall(function() hb.style.height = 24; hb.style.top_margin = 0; hb.style.padding = {0, 8} end)
  local mb = add_el(head, {type = "button", name = "toc_radio_map", caption = {"toc-ui.map-button"},
    tooltip = {"toc-ui.map-button-tooltip"}})
  pcall(function() mb.style.height = 24; mb.style.top_margin = 0; mb.style.padding = {0, 8} end)
  -- the Company Ledger: every Company plate found (scripts/records.lua, since 0.10.0)
  local lb = add_el(head, {type = "button", name = "toc_radio_ledger", caption = {"toc-records.ledger-button"},
    tooltip = {"toc-records.ledger-button-tooltip"}})
  pcall(function() lb.style.height = 24; lb.style.top_margin = 0; lb.style.padding = {0, 8} end)
  add_el(head, {type = "button", name = "toc_radio_close", caption = "x", style = "mini_button"})
  local inner = add_el(f, {type = "frame", name = "inner", direction = "vertical", style = "inside_shallow_frame_with_padding"})
  add_el(inner, {type = "label", name = "who", caption = {"toc-ui.speaker"}, style = "caption_label"})
  local body = add_el(inner, {type = "label", name = "body", caption = ""})
  pcall(function()
    body.style.single_line = false
    body.style.maximal_width = 380
    body.style.width = 380
  end)
  -- a postcard's picture, under its line (the three after the end, v0.13.1)
  local card = add_el(inner, {type = "sprite", name = "card"})
  card.visible = false
  pcall(function() card.style.top_margin = 6 end)
  -- The history sits under the current message, behind its own rule and title,
  -- so the two never read as one text.
  local hhead = add_el(inner, {type = "flow", name = "hhead", direction = "vertical"})
  hhead.visible = false
  add_el(hhead, {type = "line"})
  local ht = add_el(hhead, {type = "label", caption = {"toc-ui.radio-log-title"}, style = "caption_label"})
  pcall(function() hhead.style.top_margin = 10; ht.style.top_margin = 4 end)
  local hist = add_el(inner, {type = "scroll-pane", name = "hist"})
  hist.visible = false
  pcall(function() hist.style.maximal_height = 360; hist.style.width = 380; hist.style.top_margin = 4 end)
  pcall(function()
    local res, scale = player.display_resolution, player.display_scale
    -- Top left, under the mod buttons, so it never covers the minimap or research.
    f.location = {x = math.floor(12 * scale), y = math.floor(110 * scale)}
  end)
  -- a question still open gets its buttons back in the new window (lib.on_radio_built: ask.restore)
  if lib.on_radio_built then pcall(lib.on_radio_built, player) end
  -- the Valley map, open on arrival when the first message comes in, stays over the radio (0.15.2)
  local map = screen.toc_valley_map
  if map and map.valid then pcall(function() map.bring_to_front() end) end
  if was_visible ~= nil then
    f.visible = was_visible
    local log_ = storage.radio and storage.radio.log or {}
    local last = log_[#log_]
    if last then f.inner.body.caption = last.id and {"toc-radio." .. last.id} or (last.text or "") end
  end
  return f
end

-- The radio button sits in the shared mod button row (next to Informatron and
-- other mods), as a square sprite button with our own icon.

function lib.ensure_toggle(player)
  local top = player.gui.top
  if top.toc_radio_toggle and top.toc_radio_toggle.valid then top.toc_radio_toggle.destroy() end -- old text button
  local flow = mod_gui and mod_gui.get_button_flow(player) or top
  if flow.toc_radio_toggle and flow.toc_radio_toggle.valid then return end
  add_el(flow, {
    type = "sprite-button", name = "toc_radio_toggle",
    sprite = (storage.radio and storage.radio.live) and "toc-relay-radio-live" or "toc-relay-radio",
    style = mod_gui and mod_gui.button_style or nil,
    tooltip = {"toc-ui.radio-tooltip"},
  })
end

local function clock(tick)
  local sec = math.floor(tick / 60)
  return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end

-- Every message heard so far, newest first, each with its number and game time.
function lib.fill_history(player)
  local f = lib.radio_frame(player)
  local hist = f.inner.hist
  hist.clear()
  local log_ = storage.radio.log
  -- The newest one is already in the body above, so the list starts one back.
  if #log_ <= 1 then
    add_el(hist, {type = "label", caption = {"toc-ui.radio-log-empty"}})
    return
  end
  -- Numbered in the order they arrived (not the script's own message numbers,
  -- which skip the ones dropped because their ruin was already awake).
  for i = #log_ - 1, 1, -1 do
    local e = log_[i]
    local words = e.id and {"toc-radio." .. e.id} or (e.text or "")
    add_el(hist, {type = "label", caption = {"toc-ui.radio-log-entry", i, clock(e.tick or 0)}, style = "caption_label"})
    local l = add_el(hist, {type = "label", caption = words})
    pcall(function() l.style.single_line = false; l.style.maximal_width = 360; l.style.bottom_margin = 6 end)
    if i > 1 then add_el(hist, {type = "line"}) end
  end
end

function lib.show_history(player, on)
  local f = lib.radio_frame(player)
  if on == nil then on = not f.inner.hist.visible end
  f.inner.hist.visible = on
  f.inner.hhead.visible = on
  if on then f.visible = true; lib.fill_history(player) end
end

---------------------------------------------------------------------------
-- The sea is the barrier of act I (as in Story Missions): no landfill until the
-- incline wakes and the causeway is rebuilt.
---------------------------------------------------------------------------
function lib.lock_landfill(locked)
  for _, force in pairs(game.forces) do
    local tech = force.technologies and force.technologies["landfill"]
    if tech then
      pcall(function()
        tech.enabled = not locked
        tech.visible_when_disabled = true
      end)
    end
  end
end

function lib.open_landfill()
  lib.lock_landfill(false)
end

-- The sea between the acts with Cargo Ships installed (0.14.7; docs/mods-prueba.md): its boat
-- (water_transport) would cross the sound of act I and the estuary of act III by water. The
-- technology is turned off here when our scenario starts or loads (only here: since 0.15.3 nothing
-- in the data stage touches it, so other games keep it as Cargo Ships defines it) and comes on when
-- act III opens (the viaduct rebuilt); until then it shows locked. Nothing happens without the mod.
lib.SEA_TECHS = {"water_transport"}
function lib.sea_tech()
  local open = storage.act3 and storage.act3.opened ~= nil
  for _, force in pairs(game.forces) do
    for _, name in pairs(lib.SEA_TECHS) do
      local tech = force.technologies and force.technologies[name]
      if tech then
        pcall(function()
          tech.enabled = open
          tech.visible_when_disabled = true
        end)
      end
    end
  end
end

---------------------------------------------------------------------------
-- Revealing places on the game map (M) when Morwen names them, as Story Missions
-- charts each objective when it becomes active. ids: ruin ids of both acts, or
-- "halt", "causeway", "grindle", "doran".
---------------------------------------------------------------------------
local function place_area(id)
  local function around(x, y, r) return {{x - r, y - r}, {x + r, y + r}} end
  if id == "halt" then return around(layout.halt.x, layout.halt.y, 48) end
  if id == "causeway" then
    local a, b = layout.causeway.from, layout.causeway.to
    return {{math.min(a.x, b.x) - 64, math.min(a.y, b.y) - 64}, {math.max(a.x, b.x) + 64, math.max(a.y, b.y) + 64}}
  end
  if id == "grindle" then return around(L2.village.x, L2.village.y, 96) end
  if id == "doran" then return around(L2.doran.x, L2.doran.y, L2.doran.radius + 40) end
  if id == "lowkessick" then return around(L2.low_kessick.x, L2.low_kessick.y, 96) end
  if id == "bridge" then
    local b = L2.south.bridge
    return {{b.from.x - 48, b.from.y - 48}, {b.to.x + 48, b.to.y + 48}}
  end
  -- act III (layout-act3.lua): the peninsula, the viaduct, Halfway Loop and every reserved site
  if id == "saltmouth" then return {{L3.entry_x - 20, 760}, {2160, 1240}} end
  if id == "viaduct" then
    local v = L3.viaduct
    return {{v.from.x - 40, v.from.y - 40}, {v.to.x + 40, v.to.y + 40}}
  end
  -- act III's close (slice 10): the Thornfell causeway, the end of the bar, and act IV's
  -- causeway and gate as m35 charts them (docs/acto4.md «Sitios nuevos»)
  if id == "thornfell-causeway" and L3.thornfell_causeway then
    local c = L3.thornfell_causeway
    return {{c.from.x - 24, c.from.y - 24}, {c.to.x + 24, c.to.y + 24}}
  end
  if id == "works-gate" then return around(2100, 645, 32) end
  if L4 and id == "nocauseway" then
    local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
    for _, p in ipairs(L4.causeway.line) do
      x1, y1, x2, y2 = math.min(x1, p[1]), math.min(y1, p[2]), math.max(x2, p[1]), math.max(y2, p[2])
    end
    return {{x1 - 64, y1 - 64}, {x2 + 64, y2 + 64}}
  end
  if L4 and id == "gate" then return around(L4.gate.x, (L4.gate.y1 + L4.gate.y2) / 2, 32) end
  -- act IV (slice 11, v0.12.0): the furnace from afar, the compound, the offices, the launch pad
  if L4 and id == "furnace-landmark" then return around(L4.furnace.x, L4.furnace.y, 48) end
  if L4 and id == "furnace" then
    local w = L4.wall
    return {{w.left_top.x - 8, w.left_top.y - 8}, {w.right_bottom.x + 8, w.right_bottom.y + 8}}
  end
  if L4 then
    for _, st in ipairs(L4.sites or {}) do
      if st.id == id and st.land then
        local b = st.land
        return {{b.left_top.x - 16, b.left_top.y - 16}, {b.right_bottom.x + 16, b.right_bottom.y + 16}}
      end
    end
  end
  if L3.halfway and id == L3.halfway.id then
    local o = L3.halfway.origin
    return {{o.x - 210, o.y - 40}, {o.x + 210, o.y + 40}}
  end
  for _, st in ipairs(L3.sites or {}) do
    if st.id == id and st.land then
      local b = st.land
      return {{b.left_top.x - 40, b.left_top.y - 40}, {b.right_bottom.x + 40, b.right_bottom.y + 40}}
    end
  end
  if L2.tallymans and id == L2.tallymans.id then
    local b = L2.tallymans.box
    return {{b.left_top.x - 16, b.left_top.y - 16}, {b.right_bottom.x + 16, b.right_bottom.y + 16}}
  end
  for _, rs in pairs({layout.ruins, L2.ruins}) do
    for _, r in pairs(rs) do
      if r.id == id then
        local hw, hh = r.w / 2 + 48, r.h / 2 + 48
        return {{r.x - hw, r.y - hh}, {r.x + hw, r.y + hh}}
      end
    end
  end
end
lib.place_area = place_area

function lib.reveal(ids)
  local surface = game.surfaces[lib.SURFACE]
  if not surface then return end
  storage.revealed = storage.revealed or {}
  for _, id in pairs(type(ids) == "table" and ids or {ids}) do
    local area = place_area(id)
    if area then
      for _, force in pairs({game.forces["player"]}) do pcall(force.chart, surface, area) end
      storage.revealed[id] = true
    end
  end
end

-- For saves made before places were revealed: reveal what the radio has named already.
function lib.reveal_heard()
  local R = storage.radio
  if not (R and R.sent) then return end
  for id in pairs(R.sent) do
    local msg = MESSAGES[id]
    if msg and msg.reveal then lib.reveal(msg.reveal) end
  end
end

function lib.enqueue(id)
  local R = storage.radio
  if not MESSAGES[id] or R.sent[id] or R.queued[id] then return end
  -- after the victory (v0.13.1) the radio says only the postcards: everything else is dropped
  if storage.epilogue and storage.epilogue.won and not MESSAGES[id].after_end then return end
  R.queued[id] = true
  R.queue[#R.queue + 1] = id
end

-- A queued line that no longer fits (what it says has already happened): never played.
function lib.drop(id)
  local R = storage.radio
  if not (R and R.queued[id]) then return end
  for i = #R.queue, 1, -1 do
    if R.queue[i] == id then table.remove(R.queue, i) end
  end
  R.queued[id] = nil
  R.sent[id] = true
end

local function deliver(id)
  local R = storage.radio
  local msg = MESSAGES[id]
  R.sent[id] = true
  R.queued[id] = nil
  R.last_tick = game.tick
  local words = {"toc-radio." .. id}
  R.log[#R.log + 1] = {n = msg.n, id = id, tick = game.tick}
  for _, player in pairs(game.connected_players) do
    local f = lib.radio_frame(player)
    f.visible = true
    f.inner.body.caption = words
    pcall(function()
      f.inner.card.visible = msg.postcard ~= nil
      if msg.postcard then f.inner.card.sprite = msg.postcard end
    end)
    if f.inner.hist.visible then lib.fill_history(player) end
    lib.print(player, {"", "[color=1,0.72,0.66]", {"toc-ui.speaker"}, ":[/color] ", words})
    lib.sound(player, {"utility/new_objective", "utility/scenario_message", "utility/console_message"})
  end
  if msg.reveal then lib.reveal(msg.reveal) end
  if msg.live then lib.set_live() end
  if lib.on_deliver then pcall(lib.on_deliver, id, msg) end
end

function lib.radio_pump()
  local R = storage.radio
  for i = #R.queue, 1, -1 do
    local m = MESSAGES[R.queue[i]]
    if m.drop_if_awake and lib.is_awake(m.drop_if_awake) then
      R.queued[R.queue[i]] = nil
      R.sent[R.queue[i]] = true
      table.remove(R.queue, i)
    end
  end
  if #R.queue == 0 then return end
  for i, id in ipairs(R.queue) do
    if MESSAGES[id].urgent then
      table.remove(R.queue, i)
      deliver(id)
      return
    end
  end
  local gap = storage.radio_gap_ticks or settings.global["toc-radio-min-gap"].value * 3600
  if R.last_tick < 0 or game.tick - R.last_tick >= gap then
    deliver(table.remove(R.queue, 1))
  end
end

-- Discovery and timed hints for a ruin: {id, centre, study_msg, hint1, hint2, after}
-- The stuck clock starts when the player finds the ruin, or, for a ruin not found yet, once
-- every ruin in `after` is awake: then the first hint names it (and its `reveal` charts it).
-- Hints at 10 and 20 min of being stuck (apuesta, 17 Dec 2026; were 20 and 40: both blind
-- playtests gave up about 12 min after the start guide ended).
lib.HINT1_MINUTES, lib.HINT2_MINUTES = 10, 20
-- opts (act III, since 0.11.1; docs/acto3.md «La pista no llega antes de tiempo»):
--   opts.needs  a technology (or a list: any one): the clock only runs once it is researched (investigating is not
--               being stuck), counting from when it was;
--   opts.held   a function: while it returns true the clock does not run (a coast ruin before
--               the act opens).
function lib.watch(id, centre, study_msg, hint1, hint2, after, opts)
  local R = lib.ruin(id)
  if R.state == "awake" then return end
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE then
      local d = lib.dist(player.position, centre)
      if d < 45 and not R.discovered_tick then R.discovered_tick = game.tick end
      if d < 26 and study_msg then
        R.study = (R.study or 0) + 1
        if R.study >= 15 then lib.enqueue(study_msg) end
      end
    end
  end
  local since = R.discovered_tick
  if not since and after then
    for _, prev in ipairs(after) do
      local P = storage.ruins[prev]
      if not (P and P.state == "awake") then since = nil break end
      since = math.max(since or 0, P.awake_tick or 0)
    end
  end
  if opts then
    local ok = not (opts.held and opts.held())
    if ok and opts.needs then
      -- one technology, or a list of them: any one researched will do (since 0.11.3)
      local list = type(opts.needs) == "table" and opts.needs or {opts.needs}
      ok = false
      for _, n in ipairs(list) do
        local t = game.forces["player"].technologies[n]
        if t ~= nil and t.researched then ok = true end
      end
    end
    if not ok then
      R.solvable_tick = nil
      return
    end
    R.solvable_tick = R.solvable_tick or game.tick
    if since then since = math.max(since, R.solvable_tick) end
  end
  if since then
    local t = game.tick - since
    if hint1 and t >= lib.HINT1_MINUTES * 3600 then lib.enqueue(hint1) end
    if hint2 and t >= lib.HINT2_MINUTES * 3600 then lib.enqueue(hint2) end
  end
end

-- Grant a reward technology.
function lib.grant_tech(name)
  -- a technology behind a Company key comes back through its key (scripts/keys.lua)
  -- (control.lua sets lib.keys at load: no require at run time)
  if lib.keys and lib.keys.grant(name) then return end
  pcall(function()
    local t = game.forces["player"].technologies[name]
    t.enabled = true
    t.visible_when_disabled = true
    t.researched = true
  end)
end

function lib.wake_all(R)
  R.awake_tick = R.awake_tick or game.tick
  -- dead lamps come back as real lamps once the ruin has power again
  for i, e in pairs(R.entities or {}) do
    if e.valid and e.name == "toc-dead-lamp" then
      local s, pos, force = e.surface, e.position, e.force
      e.destroy()
      local lamp = s.create_entity{name = "small-lamp", position = pos, force = force}
      R.entities[i] = lamp or e
    end
  end
  for _, e in pairs(R.entities or {}) do
    if e.valid then
      lib.wake(e)
      pcall(e.create_build_effect_smoke)
    end
  end
  lib.destroy_render(R.overlay); R.overlay = nil
  lib.destroy_render(R.gap_mark); R.gap_mark = nil
  if R.gap_entity and R.gap_entity.valid then R.gap_entity.destroy() end
  R.gap_entity = nil
  R.state = "awake"
  R.awake_tick = game.tick
  lib.siren()
end

-- text: a LocalisedString, usually {"toc-msg.<key>", ...}
function lib.note(text)
  for _, player in pairs(game.connected_players) do
    lib.print(player, {"", "[color=0.6,0.6,0.6][", {"mod-name.the-old-company"}, "] ", text, "[/color]"})
  end
end

return lib
