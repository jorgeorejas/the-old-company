-- Morwen Hale, relay 7. Act I messages from the approved radio script.
-- drop_if_awake: a hint that is dropped if the washery wakes before it is sent.
-- urgent: skips the minimum gap between messages.
return {
  m1 = {
    n = 1,
    text = "...relay seven, recording. If you can hear this, your pod's beacon found our old relay, and the relay found you. Welcome to the Valley. Don't trust the maps on the walls; the Company drew them for shareholders.",
  },
  m2 = {
    n = 2,
    drop_if_awake = "washery",
    text = "You've found one of ours. Everything here still remembers how it used to work. You just have to listen to it longer than the Company ever did.",
  },
  m3 = {
    n = 3,
    drop_if_awake = "washery",
    text = "Old Tomos ran the washery for nineteen years. He used to say it was the only machine in the Valley that fed itself. Never knew what he meant. Never asked.",
  },
  m11 = {
    n = 11,
    drop_if_awake = "washery",
    text = "Tomos never wired the washery to the mains. Said a machine that needs the engines to start can't be the thing that starts the engines. He was talking about the Company. He was also talking about the washery.",
  },
  m4 = {
    n = 4,
    urgent = true,
    text = "Hear that? That's the washery. Thirty years quiet. The Company washed the coal before burning it; said the boilers lasted twice as long. They lied about most things. Not that one.",
  },
  m5 = {
    n = 5,
    text = "\"Clean coal, clean books.\" That was painted over the washery door. Half of it was true.",
  },
  m7 = {
    n = 7,
    text = "A locomotive. Good. The Valley was never a place, it was a timetable. When the trains stopped, the villages started forgetting each other.",
  },
  m6 = {
    n = 6,
    text = "That box is from the records office. If there are names in it, read them. Somebody should.",
  },
  m13 = {
    n = 13,
    drop_if_awake = "incline",
    text = "The incline never had an engine. Full wagons went down, empties came up, and the rope did the rest. My mother called it the only honest machine in the Valley: nothing in, nothing out, just weight.",
  },
  m14 = {
    n = 14,
    drop_if_awake = "incline",
    text = "If the empties won't climb, look at what's coming down. The Company ran it heavy at the top and light at the bottom, always. Load the top.",
  },
  m15 = {
    n = 15,
    urgent = true,
    text = "That's the gorge open. First time anything's gone down that rope in thirty years. The three basins are past it. Mind the weather; it rains down there like it's being paid.",
  },
  -- New lines, not in the approved script yet (prototype proposals).
  xL = {
    n = "new",
    urgent = true,
    text = "The limekilns. My grandmother burned her hands on those every winter and swore by them every spring. Lime for the mortar, lime for the fields. Half the Valley is held together with it.",
  },
  xP = {
    n = "new",
    urgent = true,
    text = "That's the Ermita drained. They flooded it the week the Company left, so nobody else could have it. Thirty years of water gone down the brook, and the coal still waiting at the bottom.",
  },
}
