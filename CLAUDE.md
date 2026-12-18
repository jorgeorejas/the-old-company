# Notes for Claude

- The design lives in `docs/` (Spanish). Read `docs/README.md` first, then the page of the area you are touching.
- **Every PR that changes the design or how the game behaves updates `docs/` in the same PR**: the area's page, and `docs/decisiones.md` for a new decision (date, who decided, where). Unconfirmed proposals are marked as «apuesta»; replaced designs move to «Histórico».
- Game text goes in `mod/the-old-company/locale/`, English and Spanish (`es-ES`) always in step; never strings in Lua. `python3 test/locale_check.py` must pass.
- Test scenarios go in `tools/factorio/test-mod/`, not in the mod. Open Factorio always muted. See `docs/herramientas.md`.
- **Every PR adds an entry to `docs/proceso/diario.md`** (Spanish) with its screenshots in `art/screens/<topic>/`. Art changes also update `docs/proceso/arte.md` (rerun `python3 art/proceso/hojas.py`). A version bump adds an entry to `mod/the-old-company/changelog.txt` and `marketing/es/changelog.txt`. See `docs/proceso/README.md`.
- Process and marketing material uses facts from the repo, git history and PRs only, and our own screenshots and sprites: never AI-generated images.
