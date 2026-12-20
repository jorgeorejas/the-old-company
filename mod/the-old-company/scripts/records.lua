-- Company records at runtime (docs/records.md; plan in docs/records-impl.md; list in record-list.lua).
--
-- A bronze plate stands by each chain's ruin. It appears when the ruin wakes (or, on the
-- Ermita Halt wall, stands covered from the start) and counts from then on: the Valley's
-- production of the chain's item, as a ten-minute average, read every 10 s. Beat the
-- Company's figure and its know-how is yours: +10 % productivity (mark 1, technology
-- toc-record-<id>) or a recipe of fixed quality (mark 2 and hidden, toc-grade-<chain>[-x]).
--
-- Plate states: absent (not in the world) -> covered (there, under soot, not counting) ->
-- counting -> beaten. Nothing in the ruins tells this file anything: it asks (records.awake).
--
-- The Company Ledger: a window of its own (radio's "Ledger" button, /toc-ledger, a click on a
-- plate), one row per plate found. Words: locale/*/records.cfg.
local lib = require("scripts.lib")
local LIST = require("record-list")
local guide = require("scripts.guide")

local R = {}
R.LIST = LIST
R.POLL = 600 -- ticks between readings (10 s)
R.ANNOUNCE_WAIT = 5 * 3600 -- with the start guide off, uncovered plates are announced after 5 min
local BY_ID = {}
for _, r in ipairs(LIST) do BY_ID[r.id] = r end
R.BY_ID = BY_ID

local WALL = {x1 = -975.5, x2 = -964.5, y = -248.5, label = {x = -970, y = -251}}
local WALL_AREA = {{-978, -252}, {-962, -242}}

local function S()
  storage.records = storage.records or {version = 1, plates = {}, announce = {}, flags = {}}
  local s = storage.records
  s.plates = s.plates or {}
  s.announce = s.announce or {}
  s.flags = s.flags or {}
  return s
end
R.state = S

local function P(id)
  local s = S()
  s.plates[id] = s.plates[id] or {state = "absent"}
  return s.plates[id]
end
R.plate = P

local function force() return game.forces["player"] end

---------------------------------------------------------------------------
-- Measuring
---------------------------------------------------------------------------
-- Units a minute of `item` (normal quality) made in the Valley, averaged over the last ten
-- minutes: get_flow_count with count = false over ten_minutes is already per minute
-- (docs/epilogo-spike.md, check G). Only the Valley counts; chests emptied and items the
-- script inserts do not, mining and hand crafting do, as in Factorio.
function R.rate(item)
  local surface = lib.surface()
  local f = force()
  if not (surface and f) then return 0 end
  local ok, v = pcall(function()
    local st = f.get_item_production_statistics(surface)
    return st.get_flow_count{name = item, category = "input",
      precision_index = defines.flow_precision_index.ten_minutes, count = false}
  end)
  return ok and tonumber(v) or 0
end

---------------------------------------------------------------------------
-- When a plate appears and counts
---------------------------------------------------------------------------
local function sig_ruin(id)
  local st = storage.sig and storage.sig.ruins
  local r = st and st[id]
  local surface = lib.surface()
  if r and surface and r.surface == surface.index then return r end
end

-- The one place that knows where each ruin keeps its state: storage.ruins (acts I and II),
-- storage.sig.ruins (signal ruins, only those in the Valley), and whatever acts III and IV bring.
function R.awake(place)
  if lib.is_awake(place) then return true end
  local r = sig_ruin(place)
  return r ~= nil and r.state == "awake"
end

function R.in_valley(place)
  return (storage.ruins and storage.ruins[place] ~= nil) or sig_ruin(place) ~= nil
end

local function heard(id)
  local radio = storage.radio
  return radio and radio.sent and radio.sent[id] and true or false
end

local function stage_of(id)
  local ok, v = pcall(function() return require("scripts.act2.village").state(id).stage end)
  return ok and v or 0
end

function R.cond(c)
  if not c then return false end
  if c.awake and R.awake(c.awake) then return true end
  if c.stage and stage_of(c.stage[1]) >= c.stage[2] then return true end
  if c.heard and heard(c.heard) then return true end
  if c.flag and S().flags[c.flag] then return true end
  local m = c.heard_if_missing
  if m and not R.in_valley(m.ruin) and heard(m.msg) then return true end
  return false
end

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
local function num(v)
  v = v or 0
  if v < 10 then return string.format("%.1f", v) end
  return string.format("%d", math.floor(v + 0.5))
end
R.num = num

local function clock(tick)
  local sec = math.floor((tick or 0) / 60)
  return string.format("%d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end

local function chain_name(r) return {"toc-record-chain." .. r.chain} end
local function site_name(r) return {"toc-record-site." .. r.at} end
-- which of a chain's plates: the year's mark, the best year or the last order
local function mark_word(r)
  if r.mark == 1 then return {"toc-records.mark-1"} end
  if r.mark == 2 then return {"toc-records.mark-2"} end
  return {"toc-records.mark-x"}
end

local function item_name(name)
  return {"?", {"item-name." .. name}, {"entity-name." .. name}}
end

-- the ruin (or event) a plate waits for, for "uncovered when ... runs again"
local function waits_for(r)
  local u = r.uncover or {}
  if u.awake then return {"toc-record-site." .. u.awake} end
  return site_name(r)
end

local function reward_text(r)
  local rw = r.reward or {}
  if rw.productivity then
    -- one recipe per plate (record-list.lua): the chain's own
    local rec = rw.productivity[1]
    return {"toc-records.reward-prod", {"?", {"recipe-name." .. rec}, item_name(rec)}}
  end
  if rw.grade then
    return {"toc-records.reward-grade", item_name(rw.grade.product), {"quality-name." .. rw.grade.quality}}
  end
  return ""
end
R.reward_text = reward_text

-- hidden plates show their figure only once the player has reached half of it
local function figure(r, p)
  if r.mark == "x" and not p.half_seen then return "???" end
  return num(r.rate)
end

-- the technology that unlocks a recipe, looked up once per recipe; the vanilla one before a
-- Company key that carries the same effect (scripts/keys.lua)
local unlocks_cache = {}
local function unlocked_by(recipe)
  if unlocks_cache[recipe] ~= nil then return unlocks_cache[recipe] or nil end
  local found, keyed = false, false
  pcall(function()
    for name, t in pairs(prototypes.technology) do
      for _, e in pairs(t.effects or {}) do
        if e.type == "unlock-recipe" and e.recipe == recipe then
          if name:find("^toc%-key%-") then keyed = keyed or name else found = found or name end
        end
      end
    end
  end)
  unlocks_cache[recipe] = found or keyed
  return unlocks_cache[recipe] or nil
end

-- "Needs research: Steel processing" while the chain's own recipe is still locked
local function needs(r)
  local f = force()
  local rec = f and f.recipes and f.recipes[r.item]
  if not rec then return nil end
  local ok, en = pcall(function() return rec.enabled end)
  if not ok or en then return nil end
  local t = unlocked_by(r.item)
  if not t then return nil end
  local ok2, name = pcall(function() return prototypes.technology[t].localised_name end)
  return ok2 and name or {"technology-name." .. t}
end

local function status_of(r, p)
  if p.state == "covered" then
    return {diode = defines.entity_status_diode.yellow, label = {"toc-records.covered", waits_for(r)}}
  elseif p.state == "beaten" then
    return {diode = defines.entity_status_diode.green,
      label = {"toc-records.beaten-status", chain_name(r), num(p.best), clock(p.beaten_tick), reward_text(r)}}
  end
  local n = needs(r)
  local label = n and {"toc-records.counting-needs", chain_name(r), figure(r, p), r.year, num(p.last), num(p.best), n}
    or {"toc-records.counting", chain_name(r), figure(r, p), r.year, num(p.last), num(p.best)}
  return {diode = defines.entity_status_diode.yellow, label = label}
end
R.status_of = status_of

local GOLD = {1, 0.82, 0.35, 1}

-- Each plate is a bronze plaque with its chain's item on the face, the game's icon at the size
-- of the game's own (second pass, 19 dic 2026, Claude: the chain and the Company's figure painted
-- over a combinator read as debug text, and the figures overlapped). No words: the chain, the
-- Company's figure and the player's own are on the plate's hover and in the Ledger. A check over
-- it in Alt-mode once beaten.
local function draw_marks(surface, r, p)
  lib.destroy_render(p.icon); lib.destroy_render(p.check)
  lib.destroy_render(p.name_letters); lib.destroy_render(p.figure_letters)
  p.icon, p.check, p.name_letters, p.figure_letters, p.fig_shown = nil, nil, nil, nil, nil
  if p.state == "covered" or p.state == "absent" or not p.at then return end
  local target = p.entity and p.entity.valid and {entity = p.entity, offset = {0, -0.83}} or {p.at.x, p.at.y - 0.83}
  local sprite = "item/" .. r.item
  local okv, valid = pcall(function() return helpers.is_valid_sprite_path(sprite) end)
  if okv and valid then
    p.icon = lib.draw("draw_sprite", {sprite = sprite, surface = surface, target = target, x_scale = 0.5, y_scale = 0.5})
  end
  if p.state == "beaten" then
    p.check = lib.draw("draw_sprite", {sprite = "virtual-signal/signal-check", surface = surface,
      target = {p.at.x, p.at.y - 1.7}, x_scale = 0.4, y_scale = 0.4, only_in_alt_mode = true})
  end
end

-- Saves from before this pass: the painted chain and figure go, each plate gets its face.
function R.after_signs()
  local surface = lib.surface()
  if not surface then return end
  for _, r in ipairs(LIST) do
    local p = storage.records and storage.records.plates and storage.records.plates[r.id]
    if p then draw_marks(surface, r, p) end
  end
end

-- One pin and one map label per site, not per plate (v0.14.4, apuesta, 19 Dec 2026, Claude, after
-- blind round 12: fifteen plates at Number One Works made thirty pins and labels on the map, and the
-- goal's pin was lost among them). The pin goes once a player has stood by the site (the plates are
-- found); the label stays: one plate's figure, or how many plates and how many beaten.
R.SEEN = 40 -- tiles from a site's nearest plate: the site is seen, its pin goes

local function sites()
  local s = S()
  s.sites = s.sites or {}
  return s.sites
end

local function site_plates(at)
  local out = {}
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if r.at == at and p.shown and p.at then out[#out + 1] = {r = r, p = p} end
  end
  return out
end

-- The site's pin, once the ground under it is charted (charting takes a few ticks: until then the
-- game refuses the tag, and the records' tick tries again).
local function site_pin(surface, site)
  -- a pin the player took off the map stays off (review of v0.14.4: it came back every 10 s)
  if site.tag and not site.tag.valid and not site.seen then site.seen, site.tag = game.tick, nil end
  if site.seen or (site.tag and site.tag.valid) or not (site.pos and site.item) then return end
  local f = force()
  if not site.charted then
    site.charted = true
    pcall(f.chart, surface, {{site.pos.x - 16, site.pos.y - 16}, {site.pos.x + 16, site.pos.y + 16}})
  end
  local ok, tag = pcall(f.add_chart_tag, surface, {position = site.pos, icon = {type = "item", name = site.item}})
  if ok and tag then
    site.tag = tag
    storage.pin_serial = (storage.pin_serial or 0) + 1
  end
end

-- Where the site's label goes on the map: under its pin, or above it, or further off, wherever no
-- site sign shown on the map (lib.sign chart) has its name: one clean label, never over another
-- (a name on the map is about 12 tiles wide and 4 high at the map's usual zoom).
local MAP_GREY = {0.85, 0.8, 0.7, 0.9}
R.LABEL_CLEAR = {x = 12, y = 4}
local function label_at(site)
  local named = {}
  for _, sg in pairs(storage.signs or {}) do
    if sg.chart then
      local e = sg.entity
      local q = (e and e.valid) and e.position or (sg.pos and {x = sg.pos[1], y = sg.pos[2]})
      if q then named[#named + 1] = q end
    end
  end
  local first
  for _, dy in ipairs({3, -3, 6, -6, 9, -9}) do
    local c = {x = site.pos.x, y = site.pos.y + dy}
    first = first or c
    local clear = true
    for _, q in ipairs(named) do
      if math.abs(q.x - c.x) < R.LABEL_CLEAR.x and math.abs(q.y - c.y) < R.LABEL_CLEAR.y then clear = false break end
    end
    if clear then return c end
  end
  return first
end
R.label_at = label_at

local function site_mark(at)
  local list = site_plates(at)
  if #list == 0 then return end
  local surface = lib.surface()
  if not surface then return end
  local st = sites()
  local site = st[at] or {}
  st[at] = site
  if not site.pos then
    -- the middle of every plate the site has in the world (covered ones too), not only those found
    local x, y, n = 0, 0, 0
    for _, r in ipairs(LIST) do
      local p = P(r.id)
      if r.at == at and p.at then x, y, n = x + p.at.x, y + p.at.y, n + 1 end
    end
    site.pos = {x = x / n, y = y / n}
  end
  site.item = list[1].r.item
  site_pin(surface, site)
  -- a name, as every site's name on the map is (v0.14.5, apuesta, 19 dic 2026, Claude: the map
  -- carries names, no figures; each plate's figure is on its hover, how many are found and beaten in
  -- the Ledger). One plate or several, the same words.
  local spot = label_at(site)
  if site.text and site.text.valid and site.label_at and lib.dist(site.label_at, spot) < 0.5 then return end
  lib.destroy_render(site.text)
  site.label_at = spot
  site.text = lib.draw("draw_text", {text = {"toc-records.map-site"}, surface = surface, target = spot,
    color = MAP_GREY, scale = 6, alignment = "center", vertical_alignment = "middle", render_mode = "chart"})
end

-- Every 10 s: a site's pin goes once a player has stood within R.SEEN tiles of one of its plates.
local function near_site(at, pos)
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if r.at == at and p.at and lib.dist(pos, p.at) <= R.SEEN then return true end
  end
  return false
end

local function sites_seen()
  local surface = lib.surface()
  if not surface then return end
  for at, site in pairs(sites()) do
    site_pin(surface, site)
    if not site.seen and site.pos then
      for _, player in pairs(game.connected_players) do
        if player.surface == surface and near_site(at, player.position) then
          site.seen = game.tick
          if site.tag and site.tag.valid then site.tag.destroy() end
          site.tag = nil
          break
        end
      end
    end
  end
end

-- An older save (until 0.14.3): a pin and a label per plate; from here, one per site.
local function sites_migrate()
  local s = S()
  if (s.sites_version or 0) >= 1 then return end
  s.sites_version = 1
  local touched = {}
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    -- p.tagged: a save of the signs branch before 0.14.5 (a pin per plate, no map text)
    if p.tag ~= nil or p.chart_text ~= nil or p.tagged then
      p.shown = true
      touched[r.at] = true
      pcall(function() if p.tag and p.tag.valid then p.tag.destroy() end end)
      lib.destroy_render(p.chart_text)
      p.tag, p.chart_text, p.tagged = nil, nil, nil
    end
  end
  for at in pairs(touched) do site_mark(at) end
end
R.sites_migrate = sites_migrate

local function refresh(r, p)
  if p.entity and p.entity.valid then
    lib.set(p.entity, "custom_status", status_of(r, p))
  end
  if p.state == "beaten" and not (p.check and p.check.valid) then
    local surface = lib.surface()
    if surface then draw_marks(surface, r, p) end
  end
  if p.shown then site_mark(r.at) end
end

---------------------------------------------------------------------------
-- In the world
---------------------------------------------------------------------------
local function dry(surface, pos)
  local ok, wet = pcall(function() return surface.get_tile(pos.x, pos.y).collides_with("water_tile") end)
  return not (ok and wet)
end

-- The real spot: the nearest free one on land within 6 tiles of the nominal one (wider for the
-- Ermita Halt plates in a save where the player built on the wall's site), found once and kept.
local function ensure_chunk(surface, pos)
  pcall(function()
    if not surface.is_chunk_generated({x = math.floor(pos.x / 32), y = math.floor(pos.y / 32)}) then
      surface.request_to_generate_chunks(pos, 1)
      surface.force_generate_chunk_requests()
    end
  end)
end

local function place_entity(surface, r, p, name)
  if not p.at then
    local want = {x = r.pos[1], y = r.pos[2]}
    ensure_chunk(surface, want)
    local at
    for _, radius in ipairs({p.radius or 6, 12, 20}) do
      local ok, found = pcall(surface.find_non_colliding_position, name, want, radius, 1)
      if ok and found and dry(surface, found) then at = found break end
    end
    at = at or want
    p.at = {x = at.x or at[1], y = at.y or at[2]}
  end
  ensure_chunk(surface, p.at)
  if p.entity and p.entity.valid then p.entity.destroy() end
  local e = lib.make(surface, name, p.at, nil, "player")
  if e then
    lib.set(e, "minable_flag", false)
    lib.set(e, "destructible", false)
    lib.set(e, "rotatable", false)
    lib.set(e, "operable", true) -- a click opens the Ledger (R.on_gui_opened)
    p.at = {x = e.position.x, y = e.position.y}
  end
  p.entity = e
  return e
end

-- a covered plate: there, under soot, not counting
local function cover(r, p)
  local surface = lib.surface()
  if not surface then return end
  place_entity(surface, r, p, "toc-record-plate-covered")
  p.state = "covered"
  refresh(r, p)
end

function R.uncover(id)
  local r, p = BY_ID[id], P(id)
  if not r or p.state == "counting" or p.state == "beaten" then return end
  local surface = lib.surface()
  if not surface then return end
  place_entity(surface, r, p, "toc-record-plate")
  p.state = "counting"
  p.uncovered_tick = game.tick
  p.last, p.best = 0, 0
  draw_marks(surface, r, p)
  local s = S()
  s.announce[#s.announce + 1] = id
  s.announce_tick = s.announce_tick or game.tick
  refresh(r, p)
end

-- Ermita Halt is only a name in the woods: the act I wall of plates stands there from the start
-- (iron and copper, the "Ermita iron works" and "Low Furnaces" of records.md). In an older save
-- it is built only if nothing of the player's stands there; if something does, its two plates
-- go to the nearest free spot within 20 tiles.
function R.build_wall(surface)
  local s = S()
  if s.wall_built then return end
  s.wall_built = true
  local mine = 0
  pcall(function()
    for _, e in pairs(surface.find_entities_filtered{area = WALL_AREA, force = "player"}) do
      if e.valid and e.type ~= "character" then mine = mine + 1 end
    end
  end)
  if mine > 0 then
    log("[the-old-company] Ermita Halt plate wall not built: the player has built there")
    for _, r in ipairs(LIST) do if r.at == "halt" then P(r.id).radius = 20 end end
    return
  end
  for _, e in pairs(surface.find_entities_filtered{area = WALL_AREA, type = {"tree", "simple-entity"}} or {}) do
    if e.valid then e.destroy() end
  end
  for x = WALL.x1, WALL.x2 do
    local w = lib.make(surface, "stone-wall", {x, WALL.y}, nil, "neutral")
    if w then lib.lock(w) end
  end
  lib.sign(surface, {"toc-records.halt-wall"}, {WALL.label.x, WALL.label.y})
end

local function show_tag(r, p)
  if not p.at or p.shown then return end
  p.shown = true
  refresh(r, p)
end

---------------------------------------------------------------------------
-- Beating a plate
---------------------------------------------------------------------------
local function give(r)
  local rw = r.reward or {}
  local f = force()
  if rw.productivity then
    lib.grant_tech("toc-record-" .. r.id)
  elseif rw.grade then
    local rec = f and f.recipes and f.recipes["toc-grade-" .. r.chain .. (r.mark == "x" and "-x" or "")]
    if rec then lib.set(rec, "enabled", true) end
  end
end

-- what is already given stays given (a reset of the technology effects, a newer list)
local function given(r)
  local rw = r.reward or {}
  local f = force()
  if rw.productivity then
    local t = f and f.technologies and f.technologies["toc-record-" .. r.id]
    return not t or t.researched
  elseif rw.grade then
    local rec = f and f.recipes and f.recipes["toc-grade-" .. r.chain .. (r.mark == "x" and "-x" or "")]
    return not rec or rec.enabled
  end
  return true
end

function R.beat(id)
  local r, p = BY_ID[id], P(id)
  if not r or p.state == "beaten" then return end
  if p.state ~= "counting" then R.uncover(id) end
  p.state = "beaten"
  p.beaten_tick = game.tick
  p.best = math.max(p.best or 0, p.last or 0)
  give(r)
  local s = S()
  if r.act == 1 and not s.m12_done then
    s.m12_done = true
    lib.enqueue("m12")
  end
  if r.radio then lib.enqueue(r.radio) end
  lib.note({"toc-records.beat-note", chain_name(r), num(p.best), reward_text(r)})
  local surface = lib.surface()
  if surface and p.at then
    p.light = lib.draw("draw_light", {sprite = "utility/light_small", surface = surface,
      target = {p.at.x, p.at.y}, scale = 1.5, intensity = 0.6, color = GOLD})
  end
  lib.siren()
  refresh(r, p)
end

---------------------------------------------------------------------------
-- Every 10 s
---------------------------------------------------------------------------
local function guide_wanted_by_someone()
  for _, player in pairs(game.connected_players) do
    local ok, v = pcall(function() return player.mod_settings["toc-guide"].value end)
    if not ok or v ~= false then return true end
  end
  return false
end

-- Plates uncovered during the start guide are announced (chat and map) once it is over, so the
-- guide never brings more than three new things at once; with the guide off, after 5 minutes.
local function announce()
  local s = S()
  if #s.announce == 0 then return end
  local ready
  local ok, fin = pcall(guide.finished)
  if ok and fin then ready = true
  elseif not guide_wanted_by_someone() and game.tick - (s.announce_tick or 0) >= R.ANNOUNCE_WAIT then ready = true end
  if not ready then return end
  local parts = {""}
  for _, id in ipairs(s.announce) do
    local r = BY_ID[id]
    if r then
      -- with the plate's mark (v0.14.3): two plates of one chain read as two different plates
      parts[#parts + 1] = {#parts == 1 and "toc-records.uncovered-one" or "toc-records.uncovered-next",
        chain_name(r), mark_word(r), site_name(r)}
      show_tag(r, P(id))
    end
  end
  -- a localised string takes at most 20 parameters: more than nine plates at once are counted
  if #parts > 10 then parts = {"toc-records.uncovered-many", #s.announce} end
  lib.note({"toc-records.uncovered", parts})
  s.announce = {}
  s.announce_tick = nil
end

function R.tick()
  if not storage.world_built then return end
  local surface = lib.surface()
  if not surface then return end
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if p.state == "absent" then
      if r.covered and (not r.appear or R.cond(r.appear)) then cover(r, p) end
      if R.cond(r.uncover) then R.uncover(r.id) end
    elseif p.state == "covered" then
      if R.cond(r.uncover) then R.uncover(r.id) end
    end
    if p.state == "counting" then
      local v = R.rate(r.item)
      p.last = v
      p.best = math.max(p.best or 0, v)
      if r.mark == "x" and p.best >= 0.5 * r.rate and not p.half_seen then
        p.half_seen = true
      end
      if v >= r.rate then R.beat(r.id) else refresh(r, p) end
    end
  end
  announce()
  sites_seen()
  for _, player in pairs(game.connected_players) do
    local f = player.gui.screen.toc_ledger
    if f and f.valid then R.update(player) end
  end
end

---------------------------------------------------------------------------
-- Setup and old saves
---------------------------------------------------------------------------
-- At the start and whenever the mod changes: the wall, plates whose ruin already woke
-- (uncovered quietly: one chat line for all, no radio), and any reward beaten but not applied.
function R.setup()
  local s = S()
  local surface = lib.surface()
  if not (surface and storage.world_built) then return end
  ensure_chunk(surface, {x = WALL.label.x, y = WALL.y})
  R.build_wall(surface)
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if p.state == "beaten" and not given(r) then give(r) end
    -- a plate that is gone from the world (removed in the editor, a broken older version): back
    if p.state ~= "absent" and not (p.entity and p.entity.valid) then
      place_entity(surface, r, p, p.state == "covered" and "toc-record-plate-covered" or "toc-record-plate")
      draw_marks(surface, r, p)
      refresh(r, p)
    end
    -- 0.14.5: the plate's lines are painted in the house style (draw_marks); the old text objects
    -- went with every other word in the air (lib.migrate_world_text). Its pin and map text, if any,
    -- become the site's (sites_migrate, below)
    p.text0, p.text1, p.text2 = nil, nil, nil
    if p.entity and p.entity.valid and p.state ~= "covered" and not (p.name_letters and p.name_letters.valid) then
      draw_marks(surface, r, p)
      refresh(r, p)
    end
  end
  s.version = math.max(s.version or 1, 1)
  sites_migrate()
  -- every site's label as this version draws it (an older save's went with the words in the air)
  for at in pairs(sites()) do site_mark(at) end
  -- the wall's covered plates now, and in an older save every plate whose ruin already woke
  -- (quietly: one chat line for them all, once the start guide is over; no radio)
  R.tick()
end

-- what /toc-status prints
function R.status()
  local found, beaten = R.count()
  return {"toc-records.found", found, #LIST, beaten}
end

function R.count()
  local found, beaten = 0, 0
  for _, r in ipairs(LIST) do
    local st = P(r.id).state
    if st ~= "absent" then found = found + 1 end
    if st == "beaten" then beaten = beaten + 1 end
  end
  return found, beaten
end

-- Where a plate stands (or will stand), for /toc-goto plate-<id>, just below it.
function R.where(id)
  local r = BY_ID[id]
  if not r then return nil end
  local at = P(id).at or {x = r.pos[1], y = r.pos[2]}
  return {x = at.x, y = at.y + 2}
end

-- Later acts set flags (the furnace decision, act IV).
function R.set_flag(name) S().flags[name] = true end

---------------------------------------------------------------------------
-- The Company Ledger
---------------------------------------------------------------------------
-- Element names all start with toc_ledger_, and none is a LuaGuiElement property (text,
-- caption, value...): the works board's lesson in 0.9.3.
local function add(parent, spec) return lib.add_el(parent, spec) end

function R.close(player)
  local f = player.gui.screen.toc_ledger
  if f and f.valid then f.destroy() end
end

local function row(tbl, r, p, focus)
  local icon = add(tbl, {type = "sprite", name = "toc_ledger_icon_" .. r.id, sprite = "item/" .. r.item,
    tooltip = reward_text(r)})
  pcall(function() icon.style.width = 32; icon.style.height = 32; icon.style.stretch_image_to_widget_size = true end)
  local name = add(tbl, {type = "label", name = "toc_ledger_name_" .. r.id,
    caption = {"toc-records.row-name", chain_name(r), mark_word(r), site_name(r)}, tooltip = reward_text(r)})
  if focus then pcall(function() name.style.font_color = GOLD end) end
  local fig = p.state == "covered" and {"toc-records.row-covered", waits_for(r)}
    or (r.mark == "x" and not p.half_seen) and {"toc-records.hidden"}
    or {"toc-records.row-company", num(r.rate), r.year}
  add(tbl, {type = "label", name = "toc_ledger_fig_" .. r.id, caption = fig})
  local cell = add(tbl, {type = "flow", name = "toc_ledger_you_" .. r.id, direction = "vertical"})
  if p.state == "covered" then
    add(cell, {type = "label", caption = {"toc-records.row-none"}})
  else
    local bar = add(cell, {type = "progressbar", name = "toc_ledger_bar_" .. r.id,
      value = math.min(1, (p.state == "beaten" and 1) or ((p.last or 0) / r.rate))})
    pcall(function() bar.style.width = 120 end)
    local you = p.state == "beaten" and {"toc-records.row-beaten", num(p.best), clock(p.beaten_tick)}
      or {"toc-records.row-you", num(p.last), num(p.best)}
    add(cell, {type = "label", name = "toc_ledger_youtxt_" .. r.id, caption = you, tooltip = reward_text(r)})
    -- under a year's mark beaten, a grey line: there is a second mark further on
    if p.state == "beaten" and r.mark == 1 then
      local later
      for _, o in ipairs(LIST) do
        if o.chain == r.chain and o.mark == 2 and P(o.id).state ~= "absent" then later = o end
      end
      local l = add(cell, {type = "label", caption = later and {"toc-records.best-later-at", site_name(later)}
        or {"toc-records.best-later"}})
      pcall(function() l.style.font_color = {0.6, 0.6, 0.6} end)
    end
  end
  add(tbl, {type = "button", name = "toc_ledger_show_" .. r.id, caption = {"toc-records.show"},
    tooltip = {"toc-records.show-tip"}, tags = {toc_ledger_show = r.id}})
  return name
end

-- what the Ledger's rows depend on, besides the numbers: which plates, in which state
local function ledger_sig()
  local t = {}
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    t[#t + 1] = p.state .. (p.half_seen and "h" or "")
  end
  return table.concat(t, ",")
end

-- Every 10 s with the Ledger open: the numbers change in place, so the list keeps its scroll;
-- it is rebuilt only when a plate appears or changes state.
function R.update(player)
  local f = player.gui.screen.toc_ledger
  if not (f and f.valid) then return end
  local tags = f.tags or {}
  if tags.toc_ledger_sig ~= ledger_sig() then return R.fill(player) end
  local pane = f.toc_ledger_inner.toc_ledger_pane
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if p.state == "counting" then
      local tbl = pane["toc_ledger_table_" .. r.act]
      local cell = tbl and tbl["toc_ledger_you_" .. r.id]
      if cell then
        if cell["toc_ledger_bar_" .. r.id] then cell["toc_ledger_bar_" .. r.id].value = math.min(1, (p.last or 0) / r.rate) end
        if cell["toc_ledger_youtxt_" .. r.id] then
          cell["toc_ledger_youtxt_" .. r.id].caption = {"toc-records.row-you", num(p.last), num(p.best)}
        end
      end
    end
  end
end

function R.fill(player, focus)
  local f = player.gui.screen.toc_ledger
  if not (f and f.valid) then return end
  f.tags = {toc_ledger_sig = ledger_sig()}
  local found, beaten = R.count()
  f.toc_ledger_inner.toc_ledger_found.caption = {"toc-records.found", found, #LIST, beaten}
  local pane = f.toc_ledger_inner.toc_ledger_pane
  pane.clear()
  local focus_el
  local any = false
  for act = 1, 4 do
    local tbl
    for _, r in ipairs(LIST) do
      local p = P(r.id)
      if r.act == act and p.state ~= "absent" then
        if not tbl then
          local h = add(pane, {type = "label", name = "toc_ledger_act_" .. act, caption = {"toc-records.act", act},
            style = "caption_label"})
          pcall(function() h.style.top_margin = 6 end)
          tbl = add(pane, {type = "table", name = "toc_ledger_table_" .. act, column_count = 5})
          pcall(function() tbl.style.horizontal_spacing = 12; tbl.style.vertical_spacing = 6 end)
        end
        local el = row(tbl, r, p, focus == r.id)
        if focus == r.id then focus_el = el end
        any = true
      end
    end
  end
  if not any then add(pane, {type = "label", name = "toc_ledger_empty", caption = {"toc-records.empty"}}) end
  -- the first ship to Nauvis (the epilogue's victory, v0.13.1): the same line as its plate
  local ep = storage.epilogue
  if ep and ep.won then
    local m = math.floor(ep.won / 3600)
    local h = add(pane, {type = "label", name = "toc_ledger_first_ship", style = "caption_label",
      caption = {"toc-ending.ledger-line", string.format("%d:%02d", math.floor(m / 60), m % 60),
        {"toc-ending.ending-" .. (ep.ending == "finish" and "finish" or "villages")}}})
    pcall(function() h.style.top_margin = 8 end)
  end
  if focus_el then pcall(pane.scroll_to_element, focus_el) end
end

function R.open(player, focus)
  local screen = player.gui.screen
  local f = screen.toc_ledger
  if not (f and f.valid) then
    f = add(screen, {type = "frame", name = "toc_ledger", direction = "vertical"})
    local head = add(f, {type = "flow", name = "toc_ledger_head", direction = "horizontal"})
    add(head, {type = "label", name = "toc_ledger_title", caption = {"toc-records.ledger"}, style = "frame_title"})
    local drag = add(head, {type = "empty-widget", name = "toc_ledger_drag", style = "draggable_space_header"})
    pcall(function()
      drag.style.horizontally_stretchable = true
      drag.style.height = 24
      drag.style.minimal_width = 24
      drag.drag_target = f
    end)
    add(head, {type = "button", name = "toc_ledger_close", caption = "x", style = "mini_button"})
    local inner = add(f, {type = "frame", name = "toc_ledger_inner", direction = "vertical",
      style = "inside_shallow_frame_with_padding"})
    add(inner, {type = "label", name = "toc_ledger_found", caption = ""})
    local desc = add(inner, {type = "label", name = "toc_ledger_desc", caption = {"toc-records.plate-desc"}})
    pcall(function() desc.style.single_line = false; desc.style.maximal_width = 640; desc.style.font_color = {0.7, 0.7, 0.7} end)
    local pane = add(inner, {type = "scroll-pane", name = "toc_ledger_pane"})
    pcall(function() pane.style.maximal_height = 480; pane.style.minimal_width = 640 end)
    pcall(function() f.auto_center = true end)
  end
  R.fill(player, focus)
  pcall(f.bring_to_front) -- over the guide and goals windows
  pcall(function() player.opened = f end)
  return f
end

function R.toggle(player)
  local f = player.gui.screen.toc_ledger
  if f and f.valid then R.close(player) else R.open(player) end
end

-- Remote view at the plate (2.x); the map tag stays if that is not possible.
local function show_on_map(player, id)
  local p = P(id)
  if not p.at then return end
  local ok = pcall(function()
    player.set_controller{type = defines.controllers.remote, position = p.at, surface = lib.surface()}
  end)
  if not ok then pcall(function() player.open_map(p.at) end) end
end

-- true if the click was ours
function R.on_gui_click(el, player)
  local name = el.name or ""
  if name == "toc_radio_ledger" then R.toggle(player) return true end
  if name == "toc_ledger_close" then R.close(player) return true end
  local tags = el.tags
  if tags and tags.toc_ledger_show then show_on_map(player, tags.toc_ledger_show) return true end
  return false
end

-- A click on a plate opens the Ledger at its row, not the combinator's window.
function R.on_gui_opened(event)
  local e = event.entity
  if not (e and e.valid) then return false end
  if e.name ~= "toc-record-plate" and e.name ~= "toc-record-plate-covered" then return false end
  local player = game.get_player(event.player_index)
  if not player then return true end
  pcall(function() player.opened = nil end)
  local focus
  for _, r in ipairs(LIST) do
    local p = P(r.id)
    if p.entity and p.entity.valid and p.entity == e then focus = r.id end
  end
  R.open(player, focus)
  return true
end

function R.on_gui_closed(event)
  local el = event.element
  if el and el.valid and el.name == "toc_ledger" then el.destroy() return true end
  return false
end

return R
