-- Radio lines for the signal ruins. They are added to the shared message table
-- at load, so scripts/radio-messages.lua (owned by the acts) needs no edit.
-- Words live in locale/*/signals.cfg under [toc-radio].
-- m19 and m20 are from the approved radio script; xS2-xS4 are prototype
-- proposals for the three later signal ruins, not in the script yet.
local MESSAGES = require("scripts.radio-messages")

local LINES = {
  m19 = {n = 19},
  m20 = {n = 20, urgent = true},
  xS2 = {n = "new", urgent = true},
  xS3 = {n = "new", urgent = true},
  xS4 = {n = "new", urgent = true},
}
for id, m in pairs(LINES) do
  if MESSAGES[id] == nil then MESSAGES[id] = m end
end
return LINES
