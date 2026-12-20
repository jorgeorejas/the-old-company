# Forum release thread (draft, not posted)

Where: forums.factorio.com > Contributions > Mods > **Mods** (f=190), <https://forums.factorio.com/viewforum.php?f=190>. One thread per mod; this one becomes the place for bug reports and updates. Posting needs a logged-in account.

Images: the forum does not host them from the repo. Upload each file as an attachment (or host it somewhere you control) and replace the `[img]` lines. Files are in this folder: `hero.jpg`, `launch.gif`, `shot-halfway-loop-ghost-trains.jpg`, `shot-staithe-collier.jpg`, `shot-grindle-row-halt.jpg`. None shows the seven Gemini-repainted Act I sprites.

The body below is BBCode, ready to paste into the phpBB editor.

---

## Title

```
[MOD 2.1] The Old Company – a story scenario where the ruins are puzzles
```

## Body

```bbcode
[img]hero.jpg[/img]

[b]The Old Company[/b] is a story scenario for Factorio 2.1. You land in the Valley, where a mining company ran its coal works until it left, all at once, thirty years ago. Everything it left behind is still there, half stopped. You wake its ruined works one by one by working out what each is missing, with a voice on the radio to guide you.

[quote]...relay seven, recording. If you can hear this, your pod's beacon found our old relay, and the relay found you. Welcome to the Valley. Don't trust the maps on the walls; the Company drew them for shareholders.[/quote]

The whole arc plays now, from the landing to the end, so here it is.

Up front: it's made with AI tools. Claude Code wrote the code and the story with me directing and playtesting, and seven Act I sprites are Blender models repainted by Gemini. The details are further down, under «How this was made».

[size=150][b]How to start it[/b][/size]
[b]Single player > New game > Mod scenarios > The Old Company.[/b] That's the whole story and the only entry the mod adds. A start guide takes you through Act I one ruin at a time, and an Act goals window through the rest, with an arrow, a map pin and live progress. Both can be turned off in Settings > Mod settings.

[size=150][b]What's in it[/b][/size]
[list]
[*][b]Four acts.[/b] Ermita Head; Cwm Doran, Samar and Emsbach; the Saltmouth coast; Number One Works. A fixed map with hand-placed ruins.
[*][b]Ruins are puzzles without words.[/b] Each one is a dead production line in grey with one piece missing. Hover to see what goes in and what comes out, build the missing piece with normal recipes and keep the line at the right rate for 60 seconds: the ruin wakes. No blueprints inside a ruin. Stuck for 10 minutes? The radio remembers something useful; at 20, something clearer.
[*][b]Morwen Hale is on the radio.[/b] She talks about the people of the Valley, never about mechanics.
[*][b]Villages and Trust.[/b] Grindle Row, Low Kessick and the villages of the coast ask for coal, bricks, bread, tins and more. Supply them and they grow and give you Trust, which rebuilds the Company's broken works. A train that stops at a village's Halt is unloaded by the villagers, and goods that come by rail earn more Trust.
[*][b]Signal ruins with ghost trains.[/b] At the Company's old junctions its ghost trains still run their timetable, and still jam. Watch a test run, read the signal box and fix the signalling.
[*][b]The Company kept the keys.[/b] Railway, Elevated rail, Circuit network and a few more technologies can't be researched: their ruins give them back.
[*][b]Company records and the Ledger.[/b] Thirty bronze plates hold the Company's old production rates, a few of them hidden. Beat one with your own lines and its recipe gets better.
[*][b]The furnace decision.[/b] At Number One's blast furnace you choose, once, whether to finish the Company's work or give it to the villages.
[*][b]Epilogue in orbit, with Space Age.[/b] Both endings go on to Upcast Station and a ship to Nauvis.
[/list]
Peaceful, no enemies. English and Spanish.

[img]launch.gif[/img]
[i]Halfway Loop, Act III: two Company ghost trains meet nose to nose on the single track by Ebbwater Halt. Fixing that is your job.[/i]

[size=150][b]Requirements and compatibility[/b][/size]
[list]
[*][b]Factorio 2.1.[/b] Space Age is optional. With it, bread and tins spoil and the epilogue plays. Without it, nothing spoils and the story ends at the furnace decision in Act IV.
[*][b]Single player.[/b] The scenario is marked multiplayer-compatible, but I've only designed and tested it for one player. If you try it in multiplayer, tell me what breaks.
[*][b]Leaves your other games alone.[/b] The mod only acts inside its own scenario. In Freeplay it says once, in the chat, where the story is, and that's all.
[*][b]Cargo Ships[/b] is an optional dependency. If you have it, its Water transport stays locked inside the scenario until Act III opens, and works as normal in every other game.
[/list]

[size=150][b]Known issues and limits[/b][/size]
[list]
[*]Multiplayer is untested.
[*]Inside the scenario, mods that add recipes or technologies can get around the Company keys. Big overhauls are not supported.
[*]Quest Book: untested. It probably turns on inside the scenario too, and its generic quests would overlap the story's goals. I'd disable it for this scenario.
[*]Art is uneven. Act I's seven buildings and the Company props (ships, signs, signal boxes) have their own art, but most ruins in the later acts are still the game's own buildings, and the Act II icons (works board, garden, grain, bread, tins) are flat.
[*]I haven't timed a full human playthrough. The design aims at about 36 hours; AI blind testers took between about 1 and 2 hours of game time for Act I.
[/list]

[img]shot-staithe-collier.jpg[/img]
[i]A collier at the ore staithe with its holds full of iron ore, and the tide gauge on the pier (Act III).[/i]

[img]shot-grindle-row-halt.jpg[/img]
[i]A train stopped at Grindle Row Halt, where the villagers unload it (Act II).[/i]

[size=150][b]How this was made[/b][/size]
I can't draw at all, but I knew exactly the look I wanted: an old coal company by the sea, soot, brick and enamel signs. So I built it with AI tools and steered every step. The code and the story were written with Claude Code; I directed it, played it and reviewed it. For seven Act I buildings (washery, lime kiln, boiler, flooded shaft, pithead, incline tub, spoil heap), Blender models fix the shape, camera and shadow, and Gemini repainted them: I picked the takes and asked for redos until they matched what I had in mind. The rest of the art is plain Blender renders, icons and the Valley map drawn in code, and in-game screenshots; the images in this post show none of those seven. If you'd rather have plain versions of them, tell me here.

The whole thing is open source (MIT), design notes included (those are in Spanish), so you can see how it was put together.

[size=150][b]Links[/b][/size]
[list]
[*]Mod portal: [url]https://mods.factorio.com/mod/the-old-company[/url]
[*]Source (MIT): [url]https://github.com/jorgeorejas/the-old-company[/url]
[*]Bug reports: [url]https://github.com/jorgeorejas/the-old-company/issues[/url]
[/list]

[b]Feedback welcome.[/b] Report bugs here or on GitHub issues, whichever is easier. If you can, say which act you were in, whether you have Space Age, your other mods, and attach factorio-current.log. And if a ruin made no sense without explanation, I really want to know which one.
```

## Notes for Jorge

- The art line in «Known issues» comes from docs/prototipo.md, «Pendiente» (sprites missing for Acts III, IV and the epilogue) and docs/arte.md (the Act II icons are flat; ships, signs and signal boxes are Blender props). Drop it if you'd rather not say it.
- The early «Up front» line is there because the research says disclosure should come before people scroll; the full «How this was made» paragraph is the portal's, word for word.
- Blind-test times are from marketing/en/faq.md («How long is it?»).
- After a new version, edit the first post and add a short reply with the changelog, so followers get notified.
