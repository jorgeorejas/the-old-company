-- Company keys (area «árbol tecnológico», decided 16 Dec 2026).
--
-- A key is a Factorio technology that leaves the lab: only waking (or finding)
-- its ruin gives it back. Each key has its own technology "toc-key-<id>" with a
-- scripted trigger ("Wake the Ermita Incline") and the same effects as the
-- vanilla ones. Data stage: data-final-fixes.lua builds them, disabled and
-- invisible, so normal games never see them. Runtime: scripts/keys.lua locks
-- the vanilla technologies in the scenario, shows a key when its ruin is found
-- and completes it when the ruin gives it back.
--
-- Shared by data and control stages: plain data only.
return {
  -- ruin = the place whose discovery shows the key (nil: hidden until granted;
  -- those ruins are not in the prototype yet); shown = in the tree from the start, with its
  -- lock text naming the ruin (railway, since 0.9.9: a round-5 veteran looked for trains
  -- early and found Railway locked with no word of which ruin gives it back)
  {id = "railway", vanilla = {"railway"}, ruin = "incline", shown = true},
  {id = "elevated-rail", vanilla = {"elevated-rail"}, ruin = "hollow-cross"},
  {id = "circuit-network", vanilla = {"circuit-network"}, ruin = "maestro"},
  {id = "fluid-wagon", vanilla = {"fluid-wagon"}, ruin = "orrin-quay"},   -- Saint Orrin quay (act III, v0.11.1)
  {id = "production-science-pack", vanilla = {"production-science-pack"}, ruin = "staithe"}, -- the ore staithe (act III close, v0.11.2)
  {id = "quality-module", vanilla = {"quality-module"}, ruin = "furnace"}, -- blast furnace (act IV, shown since v0.12.0)
  {id = "rocket-silo", vanilla = {"rocket-silo"}, ruin = "launchpad"},     -- old launch pad (act IV end, v0.13.0)
  {id = "planets", vanilla = {"planet-discovery-vulcanus", "planet-discovery-fulgora", "planet-discovery-gleba"}, ruin = "upcast"}, -- shown aboard Upcast (v0.13.0), given at Nauvis (slice 14)
}
