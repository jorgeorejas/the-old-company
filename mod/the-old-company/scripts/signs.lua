-- Every Company sign in the world, by the key of what it says (apuesta, 19 dic 2026, Claude;
-- docs/arte.md «Texto en el mundo»): its icon on the face, whether it shows on the map (a site's
-- board; the rest are plates), and for a story clue the plaque's title (the clue is its hover).
-- lib.sign reads it, so a new game and an older save (lib.migrate_world_text) make the same sign.
--
-- On the map (chart): one name per site, as the old map labels were, so a player can find each
-- ruin, village and works. Not on the map: halts, streets, the small names inside a site, notices.
local M = {}

local function item(name) return {type = "item", name = name} end
local function fluid(name) return {type = "fluid", name = name} end
local function virtual(name) return {type = "virtual", name = name} end

M.styles = {
  -- act I
  ["toc-place.washery"] = {chart = true, icon = item("toc-coal-washery")},
  ["toc-place.pumphouse"] = {chart = true, icon = item("pump")},
  ["toc-place.limekilns"] = {chart = true, icon = item("stone-brick")},
  ["toc-place.incline"] = {chart = true, icon = item("rail")},
  ["toc-place.minor1"] = {chart = true, icon = item("iron-gear-wheel")},
  ["toc-place.minor2"] = {chart = true, icon = item("wooden-chest")},
  ["toc-place.halt"] = {chart = true, icon = item("train-stop")},
  -- the strait is water from shore to shore: its name stands on the west shore, by the causeway's
  -- end (third pass: a sign is on land, beside what it names)
  ["toc-place.gorge"] = {chart = true, icon = fluid("water"), at = {x = 326, y = -26}},
  ["toc-place.causeway"] = {chart = true, icon = item("landfill")},
  ["toc-place.seam"] = {icon = item("coal")},
  ["toc-place.incline-top"] = {},
  ["toc-place.incline-foot"] = {},
  ["toc-records.halt-wall"] = {icon = item("iron-plate")},
  -- act II: the villages (their names on the map), their halts (the Halt zone is measured from
  -- the halt sign) and streets, the works, the pit, the signal boxes and what stands by the lines
  ["toc-place.grindle"] = {chart = true},
  ["toc-place.lowkessick"] = {chart = true},
  ["toc-place.samar"] = {chart = true},
  ["toc-place.emsbach"] = {chart = true},
  ["toc-place.marrow"] = {chart = true},
  ["toc-place.orrin"] = {chart = true},
  ["toc-place.ebbwater"] = {chart = true},
  ["toc-place.thornfell"] = {chart = true},
  ["toc-place.halt-of"] = {icon = item("train-stop")},
  ["toc-place.street-a"] = {},
  ["toc-place.street-b"] = {},
  ["toc-place.street-c"] = {},
  ["toc-works.emsbach-bridge"] = {chart = true, icon = item("rail")},
  ["toc-works.thornfell-causeway"] = {chart = true, icon = item("rail")},
  ["toc-works.number-one-causeway"] = {chart = true, icon = item("rail")},
  ["toc-place.maestro"] = {chart = true, icon = item("coal")},
  ["toc-place.grindle-depot"] = {icon = item("wooden-chest")},
  ["toc-place.hollow-cross"] = {chart = true, icon = item("rail-signal")},
  ["toc-place.tallymans-crossing"] = {chart = true, icon = item("rail-signal")},
  ["toc-place.longwall-crossing"] = {chart = true, icon = item("rail-signal")},
  ["toc-place.halfway-loop"] = {chart = true, icon = item("rail-signal")},
  ["toc-sig.weighbridge"] = {icon = item("rail")},
  ["toc-sig.loader"] = {icon = item("cargo-wagon")},
  ["toc-sig.to-coast"] = {icon = virtual("right-arrow")},
  -- a story clue: a plaque with its title lettered on the face, the clue on hover (no icon: an
  -- info icon on it read as the game's interface)
  ["toc-sig.clue-frozen"] = {kind = "plaque", title = {"toc-sign.clue-frozen"}},
  ["toc-sig.clue-dead-train"] = {kind = "plaque", title = {"toc-sign.clue-dead-train"}},
  ["toc-sig.clue-token"] = {kind = "plaque", title = {"toc-sign.clue-token"}},
  ["toc-sig.clue-wagon"] = {kind = "plaque", title = {"toc-sign.clue-wagon"}},
  ["toc-sig.restored"] = {icon = item("rail")},
  -- act III
  ["toc-act3.viaduct"] = {chart = true, icon = item("rail")},
  ["toc-act3.line-open"] = {icon = virtual("right-arrow"), hover = {"toc-act3.line-open-note"}},
  ["toc-place.saltmouth"] = {chart = true},
  ["toc-place.ebbwater-wells"] = {chart = true, icon = fluid("crude-oil")},
  ["toc-place.orrin-quay"] = {chart = true, icon = fluid("heavy-oil")},
  ["toc-act3.gas-main"] = {icon = fluid("petroleum-gas")},
  -- what each tank holds, a name on a plate; the heavy tank's notice (the tanker takes it) on hover
  ["toc-act3.tank-crude"] = {icon = fluid("crude-oil")},
  ["toc-act3.tank-light"] = {icon = fluid("light-oil")},
  ["toc-act3.sign-heavy"] = {icon = fluid("heavy-oil"), hover = {"toc-act3.tank-heavy"}},
  ["toc-act3.tank-heavy"] = {icon = fluid("heavy-oil")},
  ["toc-place.staithe"] = {chart = true, icon = item("iron-ore")},
  ["toc-act3.sheds"] = {icon = item("iron-ore")},
  ["toc-act3.telegraph"] = {icon = item("medium-electric-pole"), hover = {"toc-act3.telegraph-note"}},
  -- act IV and the epilogue
  ["toc-place.number-one"] = {chart = true, icon = item("iron-plate")},
  ["toc-act4.gate"] = {icon = item("gate")},
  ["toc-act4.plate-wall"] = {icon = item("iron-plate")},
  ["toc-place.furnace"] = {chart = true, icon = item("steel-plate")},
  ["toc-act4.sidings"] = {icon = item("train-stop")},
  ["toc-act4.offices"] = {},
  ["toc-act4.tip"] = {icon = item("stone")},
  ["toc-act4.control"] = {icon = item("steel-plate")},
  ["toc-act4.station-coke"] = {icon = item("coal")},
  ["toc-act4.station-stoves"] = {icon = fluid("petroleum-gas")},
  ["toc-act4.station-converter"] = {icon = item("steel-plate")},
  ["toc-act4.tank"] = {icon = fluid("petroleum-gas")},
  ["toc-place.launchpad"] = {chart = true, icon = item("rocket-silo")},
  -- the pad's drawing office (v0.14.3), a plate by its lab; the patent is on the lab's hover
  ["toc-place.pad-office"] = {icon = item("lab")},
  ["toc-place.upcast"] = {chart = true, icon = item("space-platform-foundation")},
}

-- The state a sign used to carry in its words is now on its hover (lib.sign's state). Its old
-- words stood over the gap, in open water: the sign goes where the code puts it now (at), by the
-- works' notice board on the bank or on the viaduct's bank.
local L2, L3, L4 = require("layout-act2"), require("layout-act3"), require("layout-act4")
local function board_side(b) return b and {x = b.x + 2.5, y = b.y + 0.5} end
local WORKS_AT = {
  ["toc-works.emsbach-bridge"] = board_side(L2.south and L2.south.bridge and L2.south.bridge.board),
  ["toc-works.thornfell-causeway"] = board_side(L3.thornfell_causeway and L3.thornfell_causeway.board),
  ["toc-works.number-one-causeway"] = board_side(L4.causeway and L4.causeway.board),
}
local function broken(id, style, at)
  return {id = id, style = style, state = {"toc-sign.state-broken"}, at = at}
end

-- Saves from before 0.14.5: the words that stood in the air and become a sign with other words
-- or an id the code changes them by later (every other key above comes back as it was, on its
-- own; any key not here and not above just goes: a reading or a state is put up again by its own
-- code, on its instrument or its hover).
M.migrate = {
  ["toc-works.broken"] = function(text)                                 -- "Emsbach Bridge (broken)"
    local name = text[2] and text[2][1]
    return text[2], broken("works:" .. tostring(name), name, WORKS_AT[name])
  end,
  ["toc-act3.viaduct-broken"] = function()
    return {"toc-act3.viaduct"}, broken("viaduct", "toc-act3.viaduct", L3.viaduct and L3.viaduct.label)
  end,
  ["toc-place.ledge"] = function() return {"toc-place.causeway"} end,     -- "Ermita Causeway (rebuilt)"
  ["toc-act4.gate-shut"] = function()
    return {"toc-act4.gate"}, {id = "n1-gate", state = {"toc-sign.state-shut"}}
  end,
  ["toc-act4.gate-open"] = function()
    return {"toc-act4.gate"}, {id = "n1-gate", state = {"toc-sign.state-open"}}
  end,
}

-- Saves from the first cut of the signs (world_text 1, before this pass): the signs whose words
-- were a state keep only their name, the state on the hover (lib.migrate_signs). A sign that
-- read a figure (a readout) or a key not in the list above is not put up again.
M.v2 = {
  ["toc-works.broken"] = M.migrate["toc-works.broken"],
  ["toc-act3.viaduct-broken"] = M.migrate["toc-act3.viaduct-broken"],
  ["toc-act4.gate-shut"] = M.migrate["toc-act4.gate-shut"],
  ["toc-act4.gate-open"] = M.migrate["toc-act4.gate-open"],
  ["toc-act4.control-state"] = function(text)                         -- "Furnace control: Lit"
    return {"toc-act4.control"}, {id = "n1-control", style = "toc-act4.control", state = text[2]}
  end,
}

return M
