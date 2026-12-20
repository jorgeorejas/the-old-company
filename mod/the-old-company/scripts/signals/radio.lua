-- Radio lines for the signal ruins. They are added to the shared message table
-- at load, so scripts/radio-messages.lua (owned by the acts) needs no edit.
-- Words live in locale/*/signals.cfg under [toc-radio].
-- m19 and m20 are from the approved radio script; xS2-xS4 are prototype
-- proposals for the three later signal ruins, not in the script yet; xT1 and xT2 are
-- Tallyman's stuck hints (apuesta, 17 Dec 2026, Claude, docs/records-impl.md), and xT1 charts it.
local MESSAGES = require("scripts.radio-messages")

local LINES = {
  m19 = {n = 19, reveal = {"hollowcross"}, pin = {"hollowcross"}},
  -- m19 for Hollow Cross on the ground (no elevated rails: no bridge to name), apuesta, 20 Dec 2026
  m19g = {n = 19, reveal = {"hollowcross"}, pin = {"hollowcross"}},
  m20 = {n = 20, urgent = true},
  xS2 = {n = "new", urgent = true},
  xS3 = {n = "new", urgent = true},
  xS4 = {n = "new", urgent = true},
  xT1 = {n = "new", reveal = {"tallymans-crossing"}, pin = {"tallymans-crossing"}},
  xT2 = {n = "new", reveal = {"tallymans-crossing"}, pin = {"tallymans-crossing"}},
  -- Halfway Loop's stuck hints (act III, apuesta, 18 Dec 2026, Claude, docs/acto3.md)
  xH1 = {n = "new", reveal = {"halfway-loop"}},
  xH2 = {n = "new"},
}
for id, m in pairs(LINES) do
  if MESSAGES[id] == nil then MESSAGES[id] = m end
end
return LINES
