-- The test-only mod's own script. It does something only in the "blind-play" scenario: there
-- blind_play.lua drives the player one turn at a time (tools/factorio/play.py). In its own Lua
-- state, so it cannot read the game mod's storage: it sees what the player's screen shows.
local level = script.level or {}
if level.mod_name ~= "the-old-company-tests" or level.level_name ~= "blind-play" then return end
require("blind_play")
