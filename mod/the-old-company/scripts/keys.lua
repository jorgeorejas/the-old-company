-- Company keys at runtime (see key-list.lua for the list and the idea).
--
-- setup(): in the scenario, each vanilla technology behind a key leaves the lab
--   (disabled and hidden; whatever depends on it stays blocked).
-- tick(): a key shows in the tree once its ruin has been found.
-- grant(vanilla_name): the ruin gives the key back: the key is completed by its
--   scripted trigger and the vanilla technologies become researched again.
local LIST = require("key-list") -- not "keys": that name is this file
local lib = require("scripts.lib")

local K = {}

local BY_VANILLA = {}
for _, k in ipairs(LIST) do
  for _, v in ipairs(k.vanilla) do BY_VANILLA[v] = k end
end

local function force() return game.forces["player"] end
local function tech(name) local f = force(); return f and f.technologies[name] end
local function set(t, field, value) if t then pcall(function() t[field] = value end) end end

local function state()
  storage.keys = storage.keys or {shown = {}, granted = {}}
  return storage.keys
end

function K.setup()
  local S = state()
  for _, k in ipairs(LIST) do
    if not S.granted[k.id] then
      local all_done = true
      for _, v in ipairs(k.vanilla) do
        local t = tech(v)
        if t and not t.researched then all_done = false end
      end
      if all_done then
        -- an older save already has it (e.g. the Maestro gave circuits before keys existed)
        S.granted[k.id] = true
      else
        for _, v in ipairs(k.vanilla) do
          local t = tech(v)
          if t and not t.researched then
            set(t, "enabled", false)
            set(t, "visible_when_disabled", false)
          end
        end
      end
    end
    if k.shown then S.shown[k.id] = true end
    local key = tech("toc-key-" .. k.id)
    if key and (S.shown[k.id] or S.granted[k.id]) then
      set(key, "enabled", true)
      set(key, "visible_when_disabled", true)
    end
  end
end

function K.show(id)
  local S = state()
  if S.shown[id] then return end
  S.shown[id] = true
  local key = tech("toc-key-" .. id)
  set(key, "enabled", true)
  set(key, "visible_when_disabled", true)
end

-- The ruin gives it back. Returns true when name was behind a key.
function K.grant(name)
  local k = name and BY_VANILLA[name]
  if not k then return false end
  local S = state()
  local key = tech("toc-key-" .. k.id)
  -- a key whose research is not in this game (elevated rail or quality without Space Age):
  -- nothing to give back and nothing to say
  if not key then
    local any = false
    for _, v in ipairs(k.vanilla) do if tech(v) then any = true end end
    if not any then S.granted[k.id] = true return true end
  end
  K.show(k.id)
  if key and not key.researched then
    local ok = pcall(function() force().script_trigger_research(key) end)
    if not ok or not key.researched then set(key, "researched", true) end
  end
  for _, v in ipairs(k.vanilla) do
    local t = tech(v)
    set(t, "enabled", true)
    set(t, "visible_when_disabled", true)
    set(t, "researched", true)
  end
  if not S.granted[k.id] then
    S.granted[k.id] = true
    local name_ls = key and key.localised_name or {"technology-name." .. k.vanilla[1]}
    for _, p in pairs(game.connected_players) do lib.print(p, {"toc-key.granted", name_ls}) end
  end
  return true
end

-- where: {id = function() -> found?}; filled by control.lua
K.finders = {}

function K.tick()
  local S = state()
  for _, k in ipairs(LIST) do
    if k.ruin and not S.shown[k.id] and not S.granted[k.id] then
      local f = K.finders[k.ruin]
      if f and f() then K.show(k.id) end
    end
  end
end

function K.status()
  local S = state()
  local out = {}
  for _, k in ipairs(LIST) do
    out[#out + 1] = k.id .. "=" .. (S.granted[k.id] and "granted" or S.shown[k.id] and "shown" or "hidden")
  end
  return table.concat(out, " ")
end

return K
