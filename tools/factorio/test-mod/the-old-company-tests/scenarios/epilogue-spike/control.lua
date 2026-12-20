-- Epilogue risk spike (docs/epilogo-spike.md). Freeplay plus the spike driver (spike.lua), which
-- checks each risk of the epilogue design with a real player under factorio --test-scenario.
-- The mod runs its normal scenario here too (the Valley, ruins, keys), as in the real game.
-- Needs the test-only data mod the-old-company-spike: tools/factorio/e2e_epilogue_spike.py loads both.
require('__base__/script/freeplay/control.lua')
local handler = require("event_handler")
handler.add_lib(require("spike"))
