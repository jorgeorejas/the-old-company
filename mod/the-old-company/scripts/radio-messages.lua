-- Morwen Hale, relay 7. Act I messages from the approved radio script.
-- The words live in locale/*/radio.cfg under [toc-radio], key = message id.
-- drop_if_awake: a hint that is dropped if the washery wakes before it is sent.
-- urgent: skips the minimum gap between messages.
-- reveal: places charted on the game map (M) when the message is heard (lib.reveal).
-- pin: ruins it names that get a pin on the map the first time (scripts/goals.lua, GO.PINS).
return {
  m1 = {
    n = 1,
  },
  m2 = {
    reveal = {"washery"},
    n = 2,
    drop_if_awake = "washery",
  },
  m3 = {
    n = 3,
    drop_if_awake = "washery",
  },
  m11 = {
    n = 11,
    drop_if_awake = "washery",
  },
  m4 = {
    n = 4,
    urgent = true,
  },
  m5 = {
    n = 5,
  },
  m7 = {
    reveal = {"halt"},
    n = 7,
  },
  m6 = {
    n = 6,
  },
  m13 = {
    reveal = {"incline", "causeway"},
    n = 13,
    drop_if_awake = "incline",
  },
  m14 = {
    reveal = {"incline"},
    n = 14,
    drop_if_awake = "incline",
  },
  m15 = {
    reveal = {"causeway", "grindle"},
    n = 15,
    urgent = true,
  },
  -- Act II · Cwm Doran (approved script; 8-10 from the radio sketch, with the 15 Dec changes)
  m8 = {n = 8, reveal = {"doran"}},
  m16 = {n = 16, reveal = {"grindle", "doran"}},
  m9 = {n = 9, ask = 1},
  m10a = {n = 10},
  m10b = {n = 10},
  m10c = {n = 10},
  m21 = {n = 21, ask = 2},
  m22a = {n = 22},
  m22b = {n = 22},
  m22c = {n = 22},
  m24 = {n = 24, reveal = {"maestro"}, pin = {"maestro"}, drop_if_awake = "maestro"},
  m25 = {n = 25, reveal = {"maestro"}, pin = {"maestro"}, drop_if_awake = "maestro"},
  m26 = {n = 26, urgent = true, pin = {"coast"}},
  m17 = {n = 17},
  -- Emsbach: Tallyman's Crossing is 20 tiles from where m18 fires (charted since 0.9.10)
  m18 = {n = 18, reveal = {"tallymans-crossing"}, pin = {"tallymans-crossing"}},
  -- Company records (scripts/records.lua): m12 on the first act I plate beaten, m23 on the
  -- Emsbach plate (coal's best year), each tied to the plate its words name
  m12 = {n = 12},
  m23 = {n = 23},
  -- Act III · the Saltmouth coast (approved script; triggers from docs/acto3.md, slice 8)
  m27 = {n = 27, reveal = {"saltmouth", "ebbwater-wells", "orrin", "orrin-quay"}},
  -- the LIVE turn: the radio's header goes from "recording" to "LIVE" and never back
  m28a = {n = 28, urgent = true, live = true},
  m28b = {n = 28, urgent = true, live = true},
  m28c = {n = 28, urgent = true, live = true},
  m29 = {n = 29, ask = 3},
  m30a = {n = 30},
  m30b = {n = 30},
  m30c = {n = 30},
  -- Thornfell, seen from the coast (slice 10, v0.11.2): it charts the islet and the causeway
  m31 = {n = 31, reveal = {"thornfell", "thornfell-causeway"}},
  -- the oil plate (record plastic-1, uncovered when the Ebbwater Wells wake; scripts/records.lua)
  m32 = {n = 32},
  -- the ore staithe (slice 10): its stuck hints at 10 and 20 min (scripts/act3/staithe.lua), the
  -- first one charts it; m35 when it wakes, charting the end of the bar and act IV's way in
  m33 = {n = 33, reveal = {"staithe"}, drop_if_awake = "staithe"},
  m34 = {n = 34, reveal = {"staithe"}, drop_if_awake = "staithe"},
  m35 = {n = 35, urgent = true, reveal = {"works-gate", "nocauseway", "gate"}},
  -- Act IV, Number One Works (slice 11, v0.12.0; scripts/act4/init.lua, furnace.lua): m36 on going
  -- in with the gate open, m37 (question 4) on opening the furnace ledger, m38 at the next
  -- milestone, m39 with the Number One iron plate (record iron-2, scripts/records.lua), the
  -- furnace's stuck hints at 10 and 20 minutes choked on its slag
  -- since 0.14.3 both urgent (eleventh blind round): they answer what the player just did (walking in,
  -- opening the ledger), and behind the radio's gap they played half an hour later, at the quay; m36
  -- still waiting once the furnace is awake no longer fits, and is dropped
  m36 = {n = 36, urgent = true, reveal = {"furnace", "offices"}, drop_if_awake = "furnace"},
  m37 = {n = 37, ask = 4, urgent = true, reveal = {"furnace"}},
  m38a = {n = 38},
  m38b = {n = 38},
  m38c = {n = 38},
  m39 = {n = 39},
  m40 = {n = 40, reveal = {"furnace"}, drop_if_awake = "furnace"},
  m41 = {n = 41, drop_if_awake = "furnace"},
  -- the decision (slice 12, v0.12.2; scripts/act4/decision.lua): m42 (question 5) at the furnace
  -- control with the furnace lit, m43 right after the answer or 90 s later; both urgent, so the
  -- radio's gap between messages never holds the decision up
  m42 = {n = 42, ask = 5, urgent = true},
  m43a = {n = 43, urgent = true},
  m43b = {n = 43, urgent = true},
  m43c = {n = 43, urgent = true},
  -- the epilogue (slice 13, v0.13.0; scripts/epilogue/init.lua, scripts/act4/pad.lua): E1 when the
  -- decision is taken (f = Finish the work, v = Give it to the villages), naming the launch pad;
  -- E2 and xE2 at 10 and 20 minutes stuck at the pad with Rocket fuel researched; E3 when a rocket
  -- goes up with the player; E4 aboard Upcast, E5 ten seconds later (question 6); E6 (its
  -- reaction and the thrusters' hint) at the first hover of a thruster or 3 minutes after E5;
  -- xU1 and xU2 at 10 and 20 minutes after E6
  e1f = {n = "E1", urgent = true, reveal = {"launchpad"}},
  e1v = {n = "E1", urgent = true, reveal = {"launchpad"}},
  e1s = {n = "E1", urgent = true, reveal = {"launchpad"}}, -- a save whose furnace never came
  e2 = {n = "E2", drop_if_awake = "launchpad"},
  xE2 = {n = "new", drop_if_awake = "launchpad"},
  e3 = {n = "E3", urgent = true},
  e4 = {n = "E4", urgent = true},
  e5 = {n = "E5", urgent = true, ask = 6},
  e6a = {n = "E6", urgent = true},
  e6b = {n = "E6", urgent = true},
  e6c = {n = "E6", urgent = true},
  xU1 = {n = "new", drop_if_awake = "upcast"},
  xU2 = {n = "new", drop_if_awake = "upcast"},
  -- slice 14 (v0.13.1): the endings in orbit, the flight and Nauvis (scripts/epilogue/endings.lua,
  -- victory.lua); after the victory only the postcards (`after_end`), each with its picture
  e7f = {n = "E7", urgent = true},
  e7v = {n = "E7", urgent = true},
  e8f = {n = "E8", urgent = true},
  e8v = {n = "E8", urgent = true},
  e9f = {n = "E9", urgent = true, after_end = true},
  e9v = {n = "E9", urgent = true, after_end = true},
  e9q = {n = "E9", urgent = true, after_end = true},
  -- v0.14.4: quiet most of the way, but both last questions answered (victory.last_word)
  e9r = {n = "E9", urgent = true, after_end = true},
  p1f = {n = "P1", after_end = true, postcard = "toc-postcard-1f"},
  p1v = {n = "P1", after_end = true, postcard = "toc-postcard-1v"},
  p2f = {n = "P2", after_end = true, postcard = "toc-postcard-2f"},
  p2v = {n = "P2", after_end = true, postcard = "toc-postcard-2v"},
  p3f = {n = "P3", after_end = true, postcard = "toc-postcard-3f"},
  p3v = {n = "P3", after_end = true, postcard = "toc-postcard-3v"},
  -- New lines, not in the approved script yet (prototype proposals).
  xL = {
    reveal = {"limekilns"},
    n = "new",
    urgent = true,
  },
  xP = {
    reveal = {"pumphouse"},
    n = "new",
    urgent = true,
  },
  -- the villages rebuild the Emsbach bridge with their Trust (scripts/act2/works.lua)
  xB = {n = "new", urgent = true, reveal = {"tallymans-crossing"}, pin = {"tallymans-crossing"}},
  -- Hints for the two act I ruins the approved script left without any (20 and 40 min stuck).
  -- The first hint also names the ruin, so it charts it for a player who has not found it.
  xP1 = {n = "new", reveal = {"pumphouse"}, drop_if_awake = "pumphouse"},
  xP2 = {n = "new", drop_if_awake = "pumphouse"},
  xL1 = {n = "new", reveal = {"limekilns"}, drop_if_awake = "limekilns"},
  xL2 = {n = "new", drop_if_awake = "limekilns"},
  -- a beat in the long research towards the pumphouse's piece: Steel processing is done
  xPs = {n = "new", drop_if_awake = "pumphouse"},
  -- and a second one when Engine is done (apuesta, 17 Dec 2026, Claude: round 5 still found
  -- the stretch from Steel processing to Fluid handling long and silent)
  xPe = {n = "new", drop_if_awake = "pumphouse"},
  -- Act II beats through the villages' long middle (scripts/act2/init.lua, M.beats)
  xG2 = {n = "new"},
  xBk = {n = "new"},
  xG3 = {n = "new"},
  xK1 = {n = "new", reveal = {"lowkessick"}},
  xT = {n = "new", reveal = {"bridge"}},
  -- the first train unloaded at a village's Halt (scripts/act2/village.lua)
  xR1 = {n = "new", urgent = true},
  -- Act III oil (slice 9, v0.11.1; docs/acto3.md): stuck hints at 10 and 20 min once each ruin
  -- is found with its research done (scripts/act3/wells.lua, quay.lua), and their waking
  xW1 = {n = "new", reveal = {"ebbwater-wells"}, drop_if_awake = "ebbwater-wells"},
  xW2 = {n = "new", drop_if_awake = "ebbwater-wells"},
  xW = {n = "new"},
  xQ1 = {n = "new", reveal = {"orrin-quay"}, drop_if_awake = "orrin-quay"},
  xQ2 = {n = "new", drop_if_awake = "orrin-quay"},
  xQ = {n = "new"},
  -- Thornfell's first family back (slice 10, v0.11.2; scripts/act3/init.lua)
  xTh = {n = "new"},
  -- the villages rebuild the Number One causeway (slice 11, v0.12.0; scripts/act2/works.lua)
  xN1 = {n = "new", urgent = true},
}
