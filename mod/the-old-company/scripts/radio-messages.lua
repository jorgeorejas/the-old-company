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
