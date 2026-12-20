![The Old Company](marketing/key-art.jpg)

# The Old Company

**Land in a valley a mining company abandoned thirty years ago, and bring its ruined works back to life by working out what each one is missing.**

The Old Company is a story scenario mod for Factorio 2.1. Get it from the mod portal: **[mods.factorio.com/mod/the-old-company](https://mods.factorio.com/mod/the-old-company)** (or in the game, Mods > search «The Old Company»). This repo is its source: the mod, the tools that test it in a headless Factorio, and the design. The design docs are in Spanish; the player text is in English and Spanish, and the code and its comments are in English. It was made with [Claude Code](https://claude.com/claude-code), directed by Jorge Orejas ([how](#how-its-made)). License: [MIT](LICENSE), with a note on Factorio's own assets.

## How to play · Cómo jugar

1. You need Factorio **2.1**. Space Age is optional: with it the story goes on into orbit for the epilogue (and bread and tins spoil); without it, it ends at the decision in act IV.
2. Install the mod from the [mod portal](https://mods.factorio.com/mod/the-old-company) (in the game: Mods > Install). To play this repo's version instead, copy or symlink `mod/the-old-company/` into Factorio's `mods` folder (or build the zip with `python3 tools/package.py`), and enable it.
3. **Single player > New game > Mod scenarios > The Old Company.** That is the whole game, from the landing to the end; there is no other entry to pick.

The mod does nothing in other games. In Freeplay it only says, once, in the chat, where to find the story. The start guide and the act goals can be turned off in Settings > Mod settings.

> **ES:** necesitas Factorio 2.1 (Space Age es opcional y añade el epílogo). Instala el mod desde el [portal de mods](https://mods.factorio.com/mod/the-old-company) (en el juego, Mods > Instalar), o copia `mod/the-old-company/` en la carpeta `mods`, y actívalo. Luego **Un jugador > Nuevo juego > Escenarios de mods > The Old Company**: es la historia completa y la única entrada que hay que elegir.

A story scenario for Factorio 2.1 (working title «Herencia»). Every ruin is a dead production line in grey with something missing: hover over it to see what goes in and what comes out, build the missing piece with normal recipes, keep the line at the right rate for 60 seconds, and it wakes. Morwen Hale talks you through the Valley on the radio from relay seven, about the people who worked here and never about mechanics. Villages ask for coal, bricks, bread and tins and pay in Trust, and Trust rebuilds the Company's broken works. Railway, Elevated rail and Circuit network can't be researched: their ruins give them back. Peaceful, fixed map, English and Spanish.

Design docs are in Spanish: start at [`docs/README.md`](docs/README.md). Player-facing text (logline, mod portal description, FAQ) is in [`marketing/`](marketing/README.md), in English and Spanish.

## Status

**v0.15.4** ([changelog](mod/the-old-company/changelog.txt)); v0.15.0 was the first release: **the whole story is playable**, from the landing to the victory.

- **Act I**, Ermita Head: the washery, pumphouse, limekilns and incline, plus two minor ruins. A start guide walks you through the first steps.
- **Act II**, the three valleys: Cwm Doran, Grindle Row, the Maestro Pit, Samar, Emsbach, Low Kessick, the signal ruins and Tallyman's Crossing.
- **Act III**, the coast: the viaduct, Halfway Loop, Saint Orrin and Marrow Bank, the Ebbwater wells, the quay, the ore staithe and Thornfell.
- **Act IV**, Number One Works: the wall and its gate, the blast furnace, the decision at the furnace control and the old launch pad.
- **Epilogue** (needs Space Age): Upcast Station in orbit, either ending ("Finish the work" or "Give it to the villages"), the flight to Nauvis, the victory and Morwen's postcards.
- The Company records: plates to beat on the old works, and The Company Ledger.
- The Company's signs: place names on boards, plates and bronze plaques modelled in Blender, the main ones also on the map; figures and states on hover.
- A scripted player plays the whole arc with both endings in the automatic tests, and saves from 0.10.0 on load and play on. AI players have played it blind in twelve rounds, and on a big base (24,000 machines) the mod's scripts cost about 0.03 ms per tick ([`docs/rendimiento.md`](docs/rendimiento.md)). The full state is in [`docs/prototipo.md`](docs/prototipo.md).

## Screenshots

| | |
| --- | --- |
| ![Start guide and radio at the washery](art/screens/guia-inicio/guide-washery.png) | ![The Company's map of the Valley](mod/the-old-company/graphics/gui/valley-map-en.png) |
| The start guide and Morwen's radio at the washery (v0.9.5, Spanish client) | The Company's map of the Valley, shown on arrival |
| ![Works board at the Emsbach bridge](art/screens/jugable/works-board.png) | ![The awake limekilns](marketing/source/limekilns-awake.jpg) |
| The works board at the Emsbach bridge: Trust rebuilds it | The limekilns awake (drawn headless, v0.9.5) |

More, with the story of each one: [making-of diary](docs/proceso/diario.md) and [art gallery](docs/proceso/arte.md).

## How it's made

Jorge Orejas is the creative director and makes every decision; Claude (Claude Code) writes the code, the design docs and the art pipeline, and its proposals stay marked as «apuesta» until Jorge confirms them. Each design area opens with a playable sketch in claude.ai and closes with a list of decisions. Sprites are our own: Blender blockouts with Factorio's camera, repainted with Vertex AI and clipped to the blockout's silhouette; AI-generated isometric images were rejected. Claude also plays the game: a muted, headless Factorio runs the end-to-end tests and draws the screenshots, and AI players play it blind, turn by turn (`tools/factorio/play.py`, [blind playtests](docs/proceso/pruebas-a-ciegas.md)). The whole story, with dates and screenshots, is in [`docs/proceso/`](docs/proceso/README.md).

## Repository

| Folder | What's in it |
| --- | --- |
| [`mod/the-old-company/`](mod/the-old-company/) | The mod itself (zip this folder to install it). Text lives in `locale/<lang>/`, English and `es-ES` always in step. |
| [`docs/`](docs/README.md) | The design, in Spanish: one page per area, decisions with date and who took them, open bets and what is pending. |
| [`docs/proceso/`](docs/proceso/README.md) | How the mod is being made: diary, blind playtests, art making-of. |
| [`marketing/`](marketing/README.md) | Key art, banner, mod portal text, FAQ, social posts and trailer storyboard, in English and Spanish. |
| [`art/`](art/) | Art sources: `blender/` (3D studio), one folder per sprite with its blockout and takes, `icons/` ([style](art/icons/STYLE.md)), `map/` (the Valley map), `screens/` (our screenshots), `proceso/` (sheets for the making-of). |
| [`test/`](test/) | Lua harness (fengari) with mocks for the data and control stages, and the locale check. |
| [`tools/factorio/`](tools/factorio/README.md) | A headless Factorio of our own: RCON CLI, MCP server, end-to-end tests, screenshots. |
| `vertex-gen.sh` | The Vertex AI (Gemini) call that repaints Blender renders; needs your own Google Cloud project in `VERTEX_PROJECT` ([setup](docs/arte.md#vertex-ai)). |

### Tests

```sh
npm install
node test/run.js test/data_test.lua      # also control_test2 and gate_freeplay_test
python3 test/locale_check.py             # same keys in en and es-ES
python3 -m tools.factorio.e2e_act1       # in the real game, headless and muted
```

The full list of in-game tests is in [`docs/herramientas.md`](docs/herramientas.md).

Factorio's own graphics are used only as style references and are never committed (see `.gitignore`). Screenshots of the game in `art/screens/` and `marketing/` are ours.

## License

[MIT](LICENSE), © 2026 Jorge Orejas: the code, the locale text, our sprites, icons and Blender scripts. Factorio and its assets are © Wube Software and are not covered, and that includes what shows in the game screenshots. Seven act I building sprites were repainted with Vertex AI (Gemini) over our own Blender blockouts ([docs/arte.md](docs/arte.md)). The mod zip ships the same [LICENSE](mod/the-old-company/LICENSE).

## Rules for every pull request

- A PR that changes the design or how the game behaves also updates `docs/`: the page of the area it touches, and [`docs/decisiones.md`](docs/decisiones.md) when there is a new decision (with its date and who took it). Bets nobody has confirmed are marked as bets; replaced designs move to a «Histórico» section instead of being deleted.
- Every PR adds an entry to the [diary](docs/proceso/diario.md), with its screenshots. Art changes also update the [art making-of](docs/proceso/arte.md).
- A PR that bumps the mod version adds an entry to [`changelog.txt`](mod/the-old-company/changelog.txt) and to its Spanish copy in [`marketing/es/changelog.txt`](marketing/es/changelog.txt).
