-- Company records (docs/records.md, plan in docs/records-impl.md).
--
-- Thirty bronze plates: twelve chains with two marks each (mark 1 = the year's mark, mark 2 =
-- the best year) and six hidden ones ("Last order", mark "x"). A plate counts the chain's
-- production in the Valley as a ten-minute average from the moment it is uncovered; beating
-- it gives the Company's know-how back. Data stage: data-final-fixes.lua builds a technology
-- per mark 1 (toc-record-<id>, +10 % productivity) and a fixed-quality recipe per mark 2 and
-- hidden plate (toc-grade-<chain>[-x]). Runtime: scripts/records.lua.
--
-- Shared by data and control stages: plain data only.
--
-- Fields
--   id       <chain>-<mark>
--   chain    the chain's name in the locale ([toc-record-chain]) and in toc-grade-<chain>
--   item     what is counted, in the Valley's production statistics (normal quality)
--   mark     1, 2 or "x"
--   act      the act the mark belongs to (m12 waits for the first act I plate beaten)
--   rate     the Company's figure, per minute, ten-minute average
--   year     the year on the plate (made up, to be tuned while playing the arc)
--   at       the site ([toc-record-site] in the locale)
--   pos      nominal position in the Valley; the real one is the nearest free tile
--   covered  in the world from the start (or from `appear`), covered in soot, not counting
--   appear   for a covered plate that is not there from the start: when it shows up covered
--   uncover  when it starts counting. Any of:
--              awake = ruin id (storage.ruins or a signal ruin in the Valley)
--              stage = {village id, stage}
--              heard = radio message id (already sent)
--              flag  = storage.records.flags[flag] (set by later acts: the furnace decision)
--              heard_if_missing = {ruin = id, msg = id}: uncovers when msg is heard, but only
--                while the ruin is not in the Valley (Tallyman's Crossing is not yet: see
--                docs/records-impl.md, section 10)
--   reward   productivity = {recipes}   (mark 1)
--            grade = {product, quality, times, time_mult}   (mark 2 and hidden)
--   radio    message queued when this plate is beaten (m12 is any act I plate: see records.lua)
return {
  -- Act I · Ermita Head
  {id = "coal-1", chain = "coal", item = "coal", mark = 1, act = 1, rate = 90, year = 9,
   at = "washery", pos = {-722, -211}, uncover = {awake = "washery"},
   reward = {productivity = {"toc-wash-coal"}}},
  {id = "iron-1", chain = "iron", item = "iron-plate", mark = 1, act = 1, rate = 60, year = 12,
   at = "halt", pos = {-973, -246}, covered = true, uncover = {awake = "washery"},
   reward = {productivity = {"iron-plate"}}},
  {id = "copper-1", chain = "copper", item = "copper-plate", mark = 1, act = 1, rate = 45, year = 14,
   at = "halt", pos = {-967, -246}, covered = true, uncover = {awake = "washery"},
   reward = {productivity = {"copper-plate"}}},
  {id = "brick-1", chain = "brick", item = "stone-brick", mark = 1, act = 1, rate = 30, year = 16,
   at = "limekilns", pos = {-460, -515}, uncover = {awake = "limekilns"},
   reward = {productivity = {"stone-brick"}}},

  -- Act II · the three basins
  {id = "steel-1", chain = "steel", item = "steel-plate", mark = 1, act = 2, rate = 20, year = 21,
   at = "maestro", pos = {876, 409}, uncover = {awake = "maestro"},
   reward = {productivity = {"steel-plate"}}},
  {id = "circuit-1", chain = "circuit", item = "electronic-circuit", mark = 1, act = 2, rate = 60, year = 26,
   at = "hollow-cross", pos = {1042, 466}, uncover = {awake = "hollow-cross"},
   reward = {productivity = {"electronic-circuit"}}},
  {id = "rail-1", chain = "rail", item = "rail", mark = 1, act = 2, rate = 30, year = 18,
   at = "tallymans-crossing", pos = {1494, 878},
   uncover = {awake = "tallymans-crossing", heard_if_missing = {ruin = "tallymans-crossing", msg = "m18"}},
   reward = {productivity = {"rail"}}},
  -- the Emsbach plate (m23): coal's best year, by Tallyman's weighbridge
  {id = "coal-2", chain = "coal", item = "coal", mark = 2, act = 2, rate = 1200, year = 19,
   at = "tallymans-crossing", pos = {1569, 895},
   uncover = {awake = "tallymans-crossing", heard_if_missing = {ruin = "tallymans-crossing", msg = "m18"}},
   reward = {grade = {product = "toc-coal-washery", quality = "uncommon", times = 2}}, radio = "m23"},
  {id = "brick-2", chain = "brick", item = "stone-brick", mark = 2, act = 2, rate = 300, year = 22,
   at = "grindle", pos = {684, -26}, uncover = {stage = {"grindle", 2}},
   reward = {grade = {product = "steel-furnace", quality = "uncommon", times = 2}}},

  -- Act III · the coast (sites from docs/acto3.md; none of these ruins is built yet)
  {id = "plastic-1", chain = "plastic", item = "plastic-bar", mark = 1, act = 3, rate = 60, year = 28,
   at = "ebbwater-wells", pos = {1708, 740}, uncover = {awake = "ebbwater-wells"},
   reward = {productivity = {"plastic-bar"}}, radio = "m32"},
  {id = "concrete-1", chain = "concrete", item = "concrete", mark = 1, act = 3, rate = 200, year = 24,
   at = "orrin-quay", pos = {2130, 1074}, uncover = {awake = "orrin-quay"},
   reward = {productivity = {"concrete"}}},
  {id = "rail-2", chain = "rail", item = "rail", mark = 2, act = 3, rate = 400, year = 27,
   at = "orrin-quay", pos = {2134, 1074}, uncover = {awake = "orrin-quay"},
   reward = {grade = {product = "rail-support", quality = "rare", times = 4}}},
  {id = "engine-1", chain = "engine", item = "engine-unit", mark = 1, act = 3, rate = 10, year = 23,
   at = "staithe", pos = {2030, 828}, uncover = {awake = "staithe"},
   reward = {productivity = {"engine-unit"}}},
  {id = "copper-2", chain = "copper", item = "copper-plate", mark = 2, act = 3, rate = 600, year = 29,
   at = "staithe", pos = {2034, 828}, uncover = {awake = "staithe"},
   reward = {grade = {product = "copper-plate", quality = "rare", times = 4}}},

  -- Act IV · Number One Works (sites from docs/acto4.md): uncovered on crossing the wall (m36)
  {id = "adv-1", chain = "adv", item = "advanced-circuit", mark = 1, act = 4, rate = 30, year = 30,
   at = "offices", pos = {2346.5, 496.5}, uncover = {heard = "m36"},
   reward = {productivity = {"advanced-circuit"}}},
  {id = "lds-1", chain = "lds", item = "low-density-structure", mark = 1, act = 4, rate = 6, year = 31,
   at = "number-one", pos = {2404, 416}, uncover = {heard = "m36"},
   reward = {productivity = {"low-density-structure"}}},
  {id = "iron-2", chain = "iron", item = "iron-plate", mark = 2, act = 4, rate = 900, year = 31,
   at = "number-one", pos = {2406, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "iron-plate", quality = "rare", times = 4}}, radio = "m39"},
  {id = "steel-2", chain = "steel", item = "steel-plate", mark = 2, act = 4, rate = 240, year = 30,
   at = "number-one", pos = {2408, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "steel-plate", quality = "rare", times = 4}}},
  {id = "circuit-2", chain = "circuit", item = "electronic-circuit", mark = 2, act = 4, rate = 1200, year = 30,
   at = "number-one", pos = {2410, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "electronic-circuit", quality = "rare", times = 4}}},
  {id = "concrete-2", chain = "concrete", item = "concrete", mark = 2, act = 4, rate = 2000, year = 29,
   at = "number-one", pos = {2412, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "medium-electric-pole", quality = "rare", times = 4}}},
  {id = "plastic-2", chain = "plastic", item = "plastic-bar", mark = 2, act = 4, rate = 600, year = 30,
   at = "number-one", pos = {2414, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "plastic-bar", quality = "rare", times = 4}}},
  {id = "engine-2", chain = "engine", item = "engine-unit", mark = 2, act = 4, rate = 90, year = 30,
   at = "number-one", pos = {2416, 416}, uncover = {heard = "m36"},
   reward = {grade = {product = "engine-unit", quality = "rare", times = 4}}},
  {id = "adv-2", chain = "adv", item = "advanced-circuit", mark = 2, act = 4, rate = 240, year = 31,
   at = "number-one", pos = {2418, 416}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "advanced-circuit", quality = "rare", times = 4}}},
  {id = "lds-2", chain = "lds", item = "low-density-structure", mark = 2, act = 4, rate = 45, year = 31,
   at = "number-one", pos = {2420, 416}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "low-density-structure", quality = "rare", times = 4}}},

  -- Last orders: covered on Number One's wall once the player is inside (m36), counting from
  -- the furnace decision; the figure shows at half (4 x the best year, docs/acto4.md)
  {id = "iron-x", chain = "iron", item = "iron-plate", mark = "x", act = 4, rate = 3600, year = 32,
   at = "number-one", pos = {2424, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "iron-plate", quality = "legendary", times = 10, time_mult = 2}}},
  {id = "steel-x", chain = "steel", item = "steel-plate", mark = "x", act = 4, rate = 960, year = 32,
   at = "number-one", pos = {2426, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "steel-plate", quality = "legendary", times = 10, time_mult = 2}}},
  {id = "circuit-x", chain = "circuit", item = "electronic-circuit", mark = "x", act = 4, rate = 4800, year = 32,
   at = "number-one", pos = {2428, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "electronic-circuit", quality = "legendary", times = 10, time_mult = 2}}},
  {id = "plastic-x", chain = "plastic", item = "plastic-bar", mark = "x", act = 4, rate = 2400, year = 32,
   at = "number-one", pos = {2430, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "plastic-bar", quality = "legendary", times = 10, time_mult = 2}}},
  {id = "adv-x", chain = "adv", item = "advanced-circuit", mark = "x", act = 4, rate = 960, year = 32,
   at = "number-one", pos = {2432, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "advanced-circuit", quality = "legendary", times = 10, time_mult = 2}}},
  {id = "lds-x", chain = "lds", item = "low-density-structure", mark = "x", act = 4, rate = 180, year = 32,
   at = "number-one", pos = {2434, 416}, covered = true, appear = {heard = "m36"}, uncover = {flag = "furnace-decision"},
   reward = {grade = {product = "low-density-structure", quality = "legendary", times = 10, time_mult = 2}}},
}
