-- Company keys at runtime (scripts/keys.lua) with a fake force: lock, show, grant.
local MOD = "mod/the-old-company/"
defines = {direction = {north = 0, east = 4, south = 8, west = 12}}
package.path = MOD .. "?.lua;" .. package.path
local techs = {}
local function T(name, researched) techs[name] = {name = name, researched = researched or false, enabled = true, visible_when_disabled = false, localised_name = {"technology-name." .. name}} end
for _, n in ipairs({"railway", "elevated-rail", "circuit-network", "fluid-wagon", "production-science-pack", "quality-module", "rocket-silo",
  "planet-discovery-vulcanus", "planet-discovery-fulgora", "planet-discovery-gleba", "automation"}) do T(n) end
for _, k in ipairs(require("key-list")) do T("toc-key-" .. k.id); techs["toc-key-" .. k.id].enabled = false end
local printed = {}
local force = {technologies = techs, script_trigger_research = function(t) t.researched = true end}
storage = {}
game = {forces = {player = force}, connected_players = {{print = function(m) printed[#printed + 1] = m end}}}
local K = require("scripts.keys")
local function check(c, msg) if not c then error(msg, 2) end end

K.setup()
check(not techs.railway.enabled and not techs["planet-discovery-gleba"].enabled, "vanilla keys leave the lab")
check(techs.automation.enabled, "the rest stays")
check(not techs["toc-key-elevated-rail"].enabled, "a key is hidden until its ruin is found")
-- since 0.9.9 the railway key is in the tree from the start, its lock text naming the incline
check(techs["toc-key-railway"].enabled and techs["toc-key-railway"].visible_when_disabled, "railway shows from the start")

local found = false
K.finders = {["hollow-cross"] = function() return found end}
K.tick(); check(not techs["toc-key-elevated-rail"].enabled, "not found yet")
found = true; K.tick()
check(techs["toc-key-elevated-rail"].enabled and techs["toc-key-elevated-rail"].visible_when_disabled, "found: the key shows")
check(not techs.railway.researched, "shown is not granted")

check(K.grant("railway") == true, "railway is behind a key")
check(techs["toc-key-railway"].researched and techs.railway.researched and techs.railway.enabled, "granted: key and vanilla researched")
check(#printed == 1, "one line in the chat")
K.grant("railway"); check(#printed == 1, "granting twice says it once")
check(K.grant("automation") == false, "not a key: left to the caller")

K.grant("planet-discovery-fulgora")
check(techs["planet-discovery-vulcanus"].researched and techs["planet-discovery-gleba"].researched, "one key, three planets")

-- an older save that already had circuits: setup leaves them alone
T("circuit-network", true); storage.keys = nil
K.setup()
check(techs["circuit-network"].researched and storage.keys.granted["circuit-network"], "already researched counts as granted")
check(not techs["elevated-rail"].enabled, "others still locked")

-- without Space Age there is no elevated rail research and no key for it: granting says nothing
techs["elevated-rail"], techs["toc-key-elevated-rail"] = nil, nil
local before = #printed
check(K.grant("elevated-rail") == true, "still a key: the caller does not try the research itself")
check(#printed == before, "no line in the chat for a key that is not in the game")
print("keys:", K.status())
print("OK keys")
