# The Old Company

Factorio 2.x mod (working title «Herencia»): you land in a valley full of the ruins of an old mining company and bring its machines back to life. Act I prototype.

- `mod/the-old-company/` the mod itself (zip this folder to install it).
- `test/` a Lua harness (fengari) with mocks for the data and control stages: `npm install`, then `node test/run.js test/data_test.lua` (also control_test2 and gate_freeplay_test).
- Text lives in `mod/the-old-company/locale/<lang>/` (en and es-ES kept in step; `python3 test/locale_check.py` fails if a key is missing in any language). Factorio's main languages get added at the end.
- The mod only acts inside its own scenario: Play > Scenarios > The Old Company. Normal games are left alone.
- `art/blender/` the 3D studio: orthographic camera at 45° stretched by √2, so renders match Factorio's 3/4 view at 64 px per tile.
- `art/sprites/` icons drawn in code.
- `docs/` the design, in Spanish: one page per area, decisions with date and who took them, open bets and what is pending. Start at [`docs/README.md`](docs/README.md).

Factorio's own graphics are used only as style references and are never committed (see `.gitignore`).

## Rule: keep `docs/` up to date

Every pull request that changes the design or how the game behaves also updates `docs/` in the same PR: the page of the area it touches, and [`docs/decisiones.md`](docs/decisiones.md) when there is a new decision (with its date and who took it). Bets nobody has confirmed are marked as bets; replaced designs move to a «Histórico» section instead of being deleted.

## Vertex AI image pipeline


Carpeta de trabajo para el arte del mod (en el Mac: `~/dev/herencia-arte`).

## Vertex AI

- **Proyecto:** `my-gcp-project` (el de `gcloud config`). La API `aiplatform.googleapis.com` está **activada**.
- **Credenciales:** las de aplicación (`gcloud auth application-default print-access-token`) funcionan.
  Las de usuario de `gcloud` (cuenta de trabajo) piden volver a entrar: `gcloud auth login` en la
  terminal antes de usar órdenes `gcloud services …` y similares. El script usa las de aplicación.
- **Cabecera de cuota:** `x-goog-user-project: my-gcp-project` en cada llamada.

### Modelos que responden (probados el 15-12-2026)

| Modelo | Región | Endpoint |
|---|---|---|
| `gemini-3-pro-image` | `global` | `https://aiplatform.googleapis.com/v1/projects/my-gcp-project/locations/global/publishers/google/models/gemini-3-pro-image:generateContent` |
| `gemini-3.1-flash-image` | `global` | igual, con `gemini-3.1-flash-image` |
| `gemini-2.5-flash-image` | `global` | igual, con `gemini-2.5-flash-image` |

Los tres devuelven PNG de 1024 × 1024 con texto solo y también editan a partir de una imagen de
entrada (probado con `gemini-3-pro-image`: `vertex-test/edit-gemini-3-pro-image.png`).
El catálogo de `us-central1` lista además `gemini-3.1-flash-image-preview` y `gemini-3.1-flash-lite-image`.

**Imagen no está disponible** en este proyecto: `imagen-4.0-generate-001`, `imagen-4.0-fast-generate-001`,
`imagen-4.0-ultra-generate-001` e `imagen-3.0-generate-002` responden «Publisher model … was not found
or your project does not have access to it» en `us-central1`, y no aparecen en el catálogo de modelos.

Recomendación: `gemini-3-pro-image` para piezas finales (mejor detalle y obedece mejor a las
referencias), `gemini-3.1-flash-image` para iterar rápido.

Pruebas en `vertex-test/` (prompt: «seamless tileable texture of weathered red industrial brick wall,
top-down flat lighting, no perspective»).

## `vertex-gen.sh`

```bash
./vertex-gen.sh <modelo> "<prompt>" <salida.png> [entrada.png ...]
```

- Con modelos Gemini, las imágenes de entrada sirven para editar o como referencias de estilo (varias).
- Variables: `ASPECT` (`1:1` por defecto), `SIZE` (`1K`, `2K`, `4K`; Gemini 3), `VERTEX_PROJECT`, `VERTEX_LOCATION`.
- Si se pide un modelo `imagen-*`, usa `:predict` en `us-central1` (hoy no responde, ver arriba).

Ejemplos:

```bash
./vertex-gen.sh gemini-3-pro-image "isometric factory boiler, top-down 3/4 view like a factory game" salida.png
./vertex-gen.sh gemini-3-pro-image "same machine but rusted and soot-stained" salida2.png salida.png
SIZE=2K ./vertex-gen.sh gemini-3-pro-image "..." grande.png referencias/boiler/boiler-N-idle.png
```

Gemini no da fondo transparente: para sprites hay que pedir fondo liso (p. ej. magenta `#FF00FF`) y
quitarlo después.

## Referencias de Factorio

Copiadas de
`~/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/data/base/graphics/entity/`
a `referencias/` (Factorio 2.0 ya no tiene carpetas `hr-`: estos archivos son la alta resolución).
Solo como referencia de estilo, ángulo y escala; **no se distribuyen con el mod**.

- `stone-furnace/`, `assembling-machine-1/`, `boiler/`, `steam-engine/`, `storage-tank/`,
  `offshore-pump/`, `burner-mining-drill/`, `wooden-chest/`, `iron-chest/`: todos los PNG de la
  entidad salvo los restos (`remnants`), con sombras, luces, fuego y reflejos.
- `pipe/`: `pipe-straight-horizontal.png` y `pipe-straight-horizontal-window.png`.
- `pipe-covers/`: las tapas de las cuatro direcciones y sus sombras.
