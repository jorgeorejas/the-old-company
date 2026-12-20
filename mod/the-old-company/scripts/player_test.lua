-- Automatic test of what needs a player, for `factorio --test-scenario the-old-company/player-test`
-- (headless, with a real player; tools/factorio/e2e_gui.py runs it). Only loaded in that scenario.
--
-- Steps run one after another from on_nth_tick(1). Each writes "TOC-TEST PASS|FAIL <name> <detail>"
-- to the log and the whole list to script-output/toc-test/results.json, then script.finish_test.
-- Log lines are for the test runner, not the player: plain English, not locale.
local M = {}
local MESSAGES = require("scripts.radio-messages")
local LAYOUT = require("layout")
local DEATH = require("scripts.death")

local api
local results = {}
local steps = {}
local cur = 1
local wait_until = 0
local data = {}

local function rec(name, ok, detail)
  results[#results + 1] = {name = name, ok = ok and true or false, detail = detail or ""}
  log(string.format("TOC-TEST %s %s %s", ok and "PASS" or "FAIL", name, detail or ""))
end

local function player() return game.get_player(1) end

local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

local function radio_frame(p)
  local f = p.gui.screen.toc_radio
  return f and f.valid and f or nil
end

local function find_toggle(p)
  local function search(el)
    if el.name == "toc_radio_toggle" then return el end
    for _, c in pairs(el.children) do
      local r = search(c)
      if r then return r end
    end
  end
  return search(p.gui.top) or search(p.gui.left)
end

local function click(p, el, button)
  api.on_gui_click({element = el, player_index = p.index, button = button or defines.mouse_button_type.left,
    alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
end

local function finish()
  local passed = true
  for _, r in pairs(results) do passed = passed and r.ok end
  helpers.write_file("toc-test/results.json", helpers.table_to_json({passed = passed, tick = game.tick,
    results = results}), false)
  log("TOC-TEST DONE " .. (passed and "passed" or "failed"))
  pcall(function() script.finish_test(passed) end)
end

-- each step returns true when done (or nothing to be called again next tick)
steps = {
  function() -- wait for the player and their character
    local p = player()
    if p and p.character and p.surface.name == api.surface then
      rec("player in the Valley", true, string.format("%s at %.1f,%.1f", p.surface.name, p.position.x, p.position.y))
      return true
    end
    if game.tick > 600 then
      rec("player in the Valley", false, p and (p.surface.name .. (p.character and "" or ", no character")) or "no player")
      return "stop"
    end
  end,
  function()
    local p = player()
    local d = dist(p.position, api.capsule)
    rec("starts at the capsule", d < 40, string.format("%.1f tiles from it", d))
    local inv = p.get_main_inventory()
    local n = inv and inv.get_item_count("toc-coal-washery") or 0
    rec("debug kit given", n >= 2, n .. " coal washeries in the inventory")
    return true
  end,
  function()
    local p = player()
    local t = find_toggle(p)
    rec("radio button", t ~= nil, t and (t.type .. " with sprite " .. tostring(t.sprite)) or "not found in top/left GUI")
    if not t then return true end
    local f = api.lib.radio_frame(p)
    f.visible = false -- whatever it was at the start
    click(p, t)
    local open = f.visible
    click(p, t)
    local closed = not f.visible
    rec("radio opens and closes with a click", open and closed, string.format("open %s, closed %s", tostring(open), tostring(closed)))
    click(p, t, defines.mouse_button_type.right)
    f = radio_frame(p)
    local hist = f and f.visible and f.inner and f.inner.hist and f.inner.hist.visible
    rec("right click opens the history", hist, hist and (#f.inner.hist.children .. " entries") or "history not shown")
    if f and f.head then
      local close
      for _, c in pairs(f.head.children) do if c.name == "toc_radio_close" then close = c end end
      if not close then
        for _, c in pairs(f.children) do if c.name == "toc_radio_close" then close = c end end
      end
      if close then
        click(p, close)
        rec("close button closes the radio", not f.visible, "")
      end
    end
    return true
  end,
  function() -- the Company Ledger: the radio's button, /toc-ledger, a click on a plate (0.10.0)
    local p = player()
    local f = api.lib.radio_frame(p)
    local b = f.head and f.head.toc_radio_ledger
    if b then click(p, b) end
    local L = p.gui.screen.toc_ledger
    local open = L ~= nil and L.valid
    rec("Ledger button opens the Ledger", open, b and (open and ("opened: " .. tostring(p.opened and p.opened.name)) or "no window")
      or "no toc_radio_ledger button")
    if b then click(p, b) end
    rec("Ledger button closes it again", not (p.gui.screen.toc_ledger and p.gui.screen.toc_ledger.valid), "")
    rec("/toc-ledger command", commands.commands["toc-ledger"] ~= nil, "")
    -- a click on the covered iron plate at Ermita Halt: the Ledger, not the combinator's window
    local plate = storage.records and storage.records.plates["iron-1"] and storage.records.plates["iron-1"].entity
    if plate and plate.valid then
      -- a player opens what is in reach: walk up to the plate first
      data.back = {x = p.position.x, y = p.position.y}
      p.teleport(p.surface.find_non_colliding_position("character", {plate.position.x, plate.position.y + 2}, 10, 1)
        or {plate.position.x, plate.position.y + 2}, p.surface)
      p.opened = plate
      data.plate_click = true
    else
      rec("click on a plate opens the Ledger", false, "no iron-1 plate in the world")
    end
    return true
  end,
  function()
    if not data.plate_click then return true end
    local p = player()
    local L = p.gui.screen.toc_ledger
    local ok = L ~= nil and L.valid and p.opened == L
    rec("click on a plate opens the Ledger", ok, "opened: " .. tostring(p.opened and (p.opened.object_name == "LuaGuiElement"
      and p.opened.name or p.opened.name)))
    p.opened = nil -- Esc
    rec("Esc closes the Ledger", not (L and L.valid), "")
    if data.back then p.teleport(data.back, p.surface) end
    return true
  end,
  function()
    local p = player()
    local r = api.lib.find_ruin("washery")
    api.goto_place(p, "washery")
    local target = {x = r.x, y = r.y + r.h / 2 + 4}
    local d = dist(p.position, target)
    rec("/toc-goto washery", d < 20, string.format("%.1f tiles from the spot below the ruin", d))
    data.walk_from = p.position
    data.walk_ticks = 0
    local tile = p.surface.get_tile(p.position.x, p.position.y)
    data.walk_tile = tile.name
    return true
  end,
  function() -- walk east for 60 ticks, as if holding D
    local p = player()
    if data.walk_ticks < 60 then
      p.walking_state = {walking = true, direction = defines.direction.east}
      data.walk_ticks = data.walk_ticks + 1
      return
    end
    local dx = p.position.x - data.walk_from.x
    local speed = prototypes.entity["character"].running_speed * 60
    rec("player walks", dx > speed * 0.5 and dx < speed * 1.6,
      string.format("%.2f tiles east in 1 s from %s (base speed %.2f)", dx, data.walk_tile, speed))
    return true
  end,
  function() -- debug: /toc-goto tallymans goes to Emsbach (0.9.10); longwall builds the signal yard
    local p = player()
    api.goto_place(p, "tallymans")
    local T = storage.sig and storage.sig.ruins and storage.sig.ruins["tallymans-crossing"]
    local d = T and T.box and T.box.valid and math.sqrt((p.position.x - T.box.position.x) ^ 2 + (p.position.y - T.box.position.y) ^ 2)
    rec("/toc-goto tallymans (Emsbach)", p.surface.name == api.surface and d ~= nil and d < 12,
      string.format("on %s, %s tiles from the signal box", p.surface.name, tostring(d and math.floor(d))))
    api.goto_place(p, "longwall")
    local inv = p.get_main_inventory()
    local n = inv and inv.get_item_count("rail-signal") or 0
    local all = storage.sig and storage.sig.ruins or {}
    local placed = {}
    for id, R in pairs(all) do if game.surfaces[R.surface].name == "toc-signal-yard" then placed[#placed + 1] = id end end
    table.sort(placed)
    -- only Longwall Crossing is left in the yard: Halfway Loop is on the coast since 0.11.0
    rec("/toc-goto longwall (signal yard)", p.surface.name == "toc-signal-yard" and #placed == 1 and n >= 12,
      string.format("on %s; yard ruins: %s; %d rail signals", p.surface.name, table.concat(placed, ", "), n))
    api.goto_place(p, "halfway")
    local H = all["halfway-loop"]
    local dh = H and H.box and H.box.valid and math.sqrt((p.position.x - H.box.position.x) ^ 2 + (p.position.y - H.box.position.y) ^ 2)
    rec("/toc-goto halfway (the coast)", p.surface.name == api.surface and dh ~= nil and dh < 12,
      string.format("on %s, %s tiles from the signal box", p.surface.name, tostring(dh and math.floor(dh))))
    api.goto_place(p, "washery")
    rec("/toc-goto back to the Valley", p.surface.name == api.surface, p.surface.name)
    return true
  end,
  function() -- the Valley map: opens for a new player, closes with its x
    local p = player()
    if not data.map_at then
      storage.map_shown = storage.map_shown or {}
      storage.map_shown[p.index] = nil -- as a player who has just arrived
      api.valley_map.first(p)
      data.map_at = game.tick
      -- not at once: the game knows the player's real screen only after on_player_created (0.15.3)
      data.map_now = p.gui.screen.toc_valley_map and p.gui.screen.toc_valley_map.valid
      return
    end
    local f = p.gui.screen.toc_valley_map
    local opened = f and f.valid
    if not opened and game.tick < data.map_at + 150 then return end
    rec("Valley map opens on arrival, a moment later", opened and not data.map_now,
      opened and string.format("sprite %s after %d ticks", api.valley_map.sprite(p), game.tick - data.map_at)
        or "no toc_valley_map frame")
    if not opened then return true end
    -- it fits the screen: the picture and its hint no wider than 85% of it (GUI units)
    local sw, sh = api.lib.screen_size(p)
    local pw, ph = f.inner.pic.style.minimal_width, f.inner.pic.style.minimal_height
    local hw = f.inner.hint.style.maximal_width
    rec("Valley map fits the screen", pw <= sw * 0.85 + 1 and ph <= sh * 0.75 + 1 and hw == pw,
      string.format("picture %dx%d, hint %d wide, screen %dx%d", pw, ph, hw, sw, sh))
    local close
    local function search(el)
      if el.name == "toc_map_close" then close = el end
      for _, c in pairs(el.children) do search(c) end
    end
    search(f)
    if close then click(p, close) end
    local gone = not (p.gui.screen.toc_valley_map and p.gui.screen.toc_valley_map.valid)
    rec("Valley map closes with its x", close ~= nil and gone, close and (gone and "closed" or "still open") or "no toc_map_close button")
    api.valley_map.first(p)
    local again = p.gui.screen.toc_valley_map
    local due = storage.map_due and storage.map_due[p.index]
    rec("Valley map opens once only", not (again and again.valid) and not due,
      (again and again.valid and "opened a second time") or (due and "due to open again") or "")
    return true
  end,
  function() -- m13 names the incline and the causeway: their chunks get charted on the game map
    local p = player()
    local msg = MESSAGES.m13
    local s = game.surfaces[api.surface]
    local function charted(pos) return p.force.is_chunk_charted(s, {math.floor(pos.x / 32), math.floor(pos.y / 32)}) end
    if not data.m13 then
      data.m13 = game.tick
      data.m13_before = charted(LAYOUT.causeway.from) or charted(LAYOUT.causeway.to)
      api.lib.reveal(msg.reveal)
      return
    end
    if game.tick < data.m13 + 120 then return end
    local o, ok = {}, true
    for _, q in pairs({{"causeway-from", LAYOUT.causeway.from}, {"causeway-to", LAYOUT.causeway.to}, {"incline", api.lib.find_ruin("incline")}}) do
      local c = charted(q[2])
      ok = ok and c
      o[#o + 1] = q[1] .. "=" .. tostring(c)
    end
    rec("m13 charts the strait", ok and not data.m13_before, "uncharted before: " .. tostring(not data.m13_before) .. "; reveal " .. table.concat(msg.reveal, ",") .. "; " .. table.concat(o, " "))
    return true
  end,
  function() -- the first radio message (m1 after 30 s, debug gap 1 min) reaches the player's window
    local log_ = storage.radio and storage.radio.log or {}
    if #log_ >= 1 then
      local f = radio_frame(player())
      rec("first radio message arrives", true, string.format("%d message(s) by %.0f s; window %s", #log_,
        game.tick / 60, f and (f.visible and "open" or "closed") or "missing"))
      return true
    end
    if game.tick > 60 * 150 then
      rec("first radio message arrives", false, "none by 150 s")
      return true
    end
  end,
  function() -- a death is never silent (v0.14.1, scripts/death.lua): run over by a locomotive
    local p = player()
    local s = game.surfaces[api.surface]
    if not data.died then
      local c = p.character
      if not (c and c.valid) then
        rec("a death says what and where", false, "no character to kill")
        return true
      end
      -- a locomotive on a rail a few tiles east, as the cause
      local x, y = 2 * math.floor(c.position.x / 2) + 9, 2 * math.floor(c.position.y / 2) + 1
      local loco
      for dy = -6, 6, 2 do
        s.create_entity{name = "straight-rail", position = {x, y + dy}, direction = defines.direction.north, force = p.force}
      end
      loco = s.create_entity{name = "locomotive", position = {x, y}, direction = defines.direction.north, force = p.force}
      local said = {}
      local real = api.lib.print
      api.lib.print = function(who, msg, ...) said[#said + 1] = msg return real(who, msg, ...) end
      data.at = {x = c.position.x, y = c.position.y}
      local ok, err = pcall(function() c.die(p.force, loco) end)
      api.lib.print = real
      data.died = game.tick
      data.loco = loco ~= nil
      -- the line in the chat: {"", colour, {"toc-msg.died", cause, gps}, "[/color]"}
      local line = said[1]
      local died = type(line) == "table" and line[3]
      local cause = type(died) == "table" and died[2]
      local key = type(cause) == "table" and cause[1] or "none"
      data.line = type(died) == "table" and died[1] == "toc-msg.died"
      data.cause = key
      data.gps = type(died) == "table" and type(died[3]) == "string" and died[3]:match("^%[gps=") ~= nil
      data.err = not ok and tostring(err) or nil
      return
    end
    if game.tick < data.died + 30 then return end
    local D = DEATH
    local d = storage.deaths and storage.deaths[p.index] or {}
    local pin = d.pins and d.pins[#d.pins] or {}
    local tag = pin.tag
    local pinned = tag and tag.valid and tag.icon and tag.icon.name == "signal-skull"
    local corpse = pin.corpse and pin.corpse.valid and pin.corpse
    local near = pinned and corpse and dist(tag.position, corpse.position) < 1
    local want = "toc-msg.died-cause-train" -- the locomotive placed above
    rec("a death says what and where", data.line and data.gps and data.cause == want and not data.err,
      string.format("chat line %s, cause %s (want %s), gps %s%s", tostring(data.line), tostring(data.cause), want,
        tostring(data.gps), data.err and (", error " .. data.err) or ""))
    rec("a skull pin marks the corpse", pinned and near, string.format("pin %s, corpse %s", tostring(pinned),
      corpse and string.format("at %.1f,%.1f", corpse.position.x, corpse.position.y) or "not found"))
    D.upkeep()
    local kept = tag and tag.valid
    if corpse then corpse.destroy() end
    D.upkeep()
    local gone = not (tag and tag.valid)
    rec("the pin stays with the corpse and goes with it", kept and gone,
      string.format("after upkeep %s, after the corpse went %s", kept and "kept" or "gone", gone and "gone" or "still there"))
    return true
  end,
}

function M.start(a)
  api = a
  script.on_nth_tick(1, function()
    if game.tick < wait_until then return end
    local step = steps[cur]
    if not step then return end
    local ok, res = pcall(step)
    if not ok then
      rec("step " .. cur, false, "Lua error: " .. tostring(res))
      res = "stop"
    end
    if res == "stop" then
      cur = #steps + 1
      finish()
    elseif res then
      cur = cur + 1
      if not steps[cur] then finish() end
    end
  end)
end

return M
