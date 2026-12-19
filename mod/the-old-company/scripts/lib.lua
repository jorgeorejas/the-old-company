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

function lib.label(surface, text, pos, scale, color)
  local a = lib.draw("draw_text", {text = text, surface = surface, target = pos, color = color or {0.85, 0.8, 0.7, 0.9},
    scale = scale or 3, alignment = "center", vertical_alignment = "middle"})
  local b = lib.draw("draw_text", {text = text, surface = surface, target = pos, color = color or {0.85, 0.8, 0.7, 0.9},
    scale = (scale or 3) * 4, alignment = "center", vertical_alignment = "middle", render_mode = "chart"})
  return a, b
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
