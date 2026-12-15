-- Morwen Hale, relay 7. Act I messages from the approved radio script.
-- The words live in locale/*/radio.cfg under [toc-radio], key = message id.
-- drop_if_awake: a hint that is dropped if the washery wakes before it is sent.
-- urgent: skips the minimum gap between messages.
return {
  m1 = {
    n = 1,
  },
  m2 = {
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
    n = 7,
  },
  m6 = {
    n = 6,
  },
  m13 = {
    n = 13,
    drop_if_awake = "incline",
  },
  m14 = {
    n = 14,
    drop_if_awake = "incline",
  },
  m15 = {
    n = 15,
    urgent = true,
  },
  -- Act II · Cwm Doran (approved script; 8-10 from the radio sketch, with the 15 Dec changes)
  m8 = {n = 8},
  m16 = {n = 16},
  m9 = {n = 9, ask = 1},
  m10a = {n = 10},
  m10b = {n = 10},
  m10c = {n = 10},
  m21 = {n = 21, ask = 2},
  m22a = {n = 22},
  m22b = {n = 22},
  m22c = {n = 22},
  m24 = {n = 24, drop_if_awake = "maestro"},
  m25 = {n = 25, drop_if_awake = "maestro"},
  m26 = {n = 26, urgent = true},
  -- New lines, not in the approved script yet (prototype proposals).
  xL = {
    n = "new",
    urgent = true,
  },
  xP = {
    n = "new",
    urgent = true,
  },
}
