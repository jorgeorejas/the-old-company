# Publicar en el portal de mods

Cómo se empaqueta The Old Company, cómo se prueba el paquete y cómo se sube a [mods.factorio.com](https://mods.factorio.com). Jorge pidió publicarlo el 20 dic 2026 y delegó en Claude las decisiones (licencia, ficha): todas las de abajo son **apuesta** hasta que las confirme.

## Decisiones

**Apuesta (20 dic 2026, Claude; Jorge delegó).** Registradas en [decisiones.md](decisiones.md#20-dic-2026-apuestas-delegadas-publicar-en-el-portal).

| Tema | Decisión | Por qué |
| --- | --- | --- |
| Versión | ~~La 0.15.2, sin subir el número~~ **Histórico:** la 0.15.3 | La revisión del paquete encontró el fallo de Cargo Ships, que pedía cambiar código (abajo) |
| Licencia | MIT (`default_mit`) | La más simple y la más común en el portal |
| Categoría | `scenarios` | El mod es un escenario con historia; `content` y `overhaul` son para mods que añaden cosas o cambian la partida normal, y este no hace nada fuera de su escenario |
| Etiquetas | `trains` | La única de la lista del portal que describe de verdad el juego (apeaderos, ruinas de señales, trenes fantasma). `logistics`, `manufacturing` o `circuit-network` también salen, pero no son de lo que va |
| Código fuente y web | Ninguno | El repo es privado |
| Transparencia | La ficha dice que está hecho con Claude Code (código y textos con ayuda de IA) y de dónde sale el arte | Ver abajo |
| Multijugador | «Un jugador; el multijugador no está probado» | `description.json` lo marca compatible, pero nunca se ha probado |
| Quest Book | Sin probar: probablemente se activa dentro del escenario y sus misiones se pisarían con las metas; se pide desactivarlo en este escenario | [mods.md](mods.md) |
| Cargo Ships | Arreglado en v0.15.3: `water_transport` se bloquea solo en nuestro escenario y hasta el acto III, en la partida (`lib.sea_tech`); en las demás queda como la define Cargo Ships, y una partida de otro modo que jugó de la 0.14.7 a la 0.15.2 la recupera una vez al actualizar. ~~Problema conocido, dicho en la ficha; se pedía desactivar The Old Company en esas partidas~~ (**Histórico:** la línea sale de la ficha). Prueba: `python3 -m tools.factorio.e2e_cargo_ships` | [mods-prueba.md](mods-prueba.md#con-cargo-ships) |

**El arte, dicho con exactitud.** El encargo pedía decir «sin imágenes de IA», pero no es del todo cierto: los siete sprites de edificios del acto I (lavadero, horno de cal, caldera, pozo inundado, bocamina, vagoneta, escombrera) son renders de Blender **repintados con Vertex AI** (Gemini) y recortados con la silueta de Blender ([arte.md](arte.md#flujo)). La ficha lo dice así: maquetas propias de Blender, esos siete repintados con un modelo de IA, iconos y plano dibujados con código, imagen del escenario, miniatura, postales y galería sacadas del juego, y ninguna imagen generada por IA desde cero. Revisado en la revisión del paquete (20 dic 2026): exacto. **Desde 0.15.3** va arriba de la página, en primera persona de Jorge, en un bloque corto «How this was made» («Cómo está hecho» en la copia en castellano): no sabe dibujar, tenía claro el aspecto, el código y la historia con Claude Code dirigidos, jugados y revisados por él, los siete sprites con la forma, la cámara y la sombra de Blender y repintados con Gemini eligiendo él las tomas, el resto del arte sin IA, y la oferta de versiones sin repintar en Discussion. Los créditos solo remiten a él. **Por qué:** las normas de la comunidad de Factorio (dic 2026) piden decir el uso de IA claro y concreto, sin disculpas ni manifiestos, y no poner imágenes tocadas por IA en la miniatura ni en la galería.

## Empaquetar

```sh
python3 tools/package.py            # dist/the-old-company_<versión>.zip
python3 tools/package.py --list     # y la lista de archivos
```

- **Nombre y carpeta.** Factorio pide que el zip se llame `{nombre}_{versión}.zip` y no pone regla a la carpeta de dentro ([mod-structure](https://lua-api.factorio.com/latest/auxiliary/mod-structure.html)); va una sola, `the-old-company_<versión>/`, como las de los mods que baja el propio juego.
- **Qué entra.** Solo lo que git sigue en `mod/the-old-company/` y lee el juego: `info.json`, `changelog.txt`, `thumbnail.png`, los `.lua` de arriba, `locale/`, `graphics/`, `prototypes/`, `scripts/` y el escenario `scenarios/the-old-company/` con su mapa (`blueprint.zip`, el fichero de verdad). Nada sin seguir (una carpeta `act-1-debug` vieja, un `.DS_Store`), ni `.py`, `.md`, pruebas o docs. Se quedan fuera `scripts/player_test.lua` y `scripts/playthrough_test.lua`: solo los piden los escenarios del mod de pruebas.
- **El mismo zip, byte a byte**, con los mismos archivos: entradas en orden, la fecha de la versión en `changelog.txt` como hora de todos, permisos fijos. Falla si `changelog.txt` no empieza por la versión de `info.json`.
- v0.15.3 (como la 0.15.2): **20,3 MB, 266 archivos** (gráficos 163, locale 28, scripts 48, escenario 6, arriba 19, prototypes 2). Casi todo es el mapa (8,6 MB) y los gráficos (10 MB).
- `dist/` está en `.gitignore`.

## Probar el paquete

```sh
python3 -m tools.factorio.e2e_package                       # empaqueta y prueba
python3 -m tools.factorio.e2e_package --no-build --dir RUTA # el zip de dist/ tal cual; carpetas en RUTA
```

En carpetas de datos nuevas (nunca la de Factorio de Jorge ni `.factorio-test`), con **solo el zip** en `mods/` y los mods que trae el juego:

1. El zip: nombre, una carpeta, `info.json`, un solo escenario (el del jugador), el mapa como fichero de verdad y sin archivos de desarrollo.
2. Con Space Age, calidad y vías elevadas: el servidor sin ventana arranca `the-old-company/the-old-company` (como `server.py`), carga el mod del zip y no el de pruebas, el Valle se construye con sus 10 ruinas dormidas, en modo pacífico, sin `/toc-wake`, corre 600 ticks y no hay errores de Lua en el registro.
3. Lo mismo con solo `base` y el mod.
4. Modo libre con el zip: con un jugador (`--test-scenario base/freeplay`), el mod de pruebas `the-old-company-probe` ve que el mod no ha puesto nada (ni superficie, ni ventana, ni dibujo, ni entidad, ni tecnología); y un servidor con solo el zip mira dentro del mod por RCON: nada en su `storage`, ninguna orden y solo el manejador del jugador nuevo (la línea del chat; desde 0.15.3 también hay uno de `on_configuration_changed`, que solo actúa al actualizar el mod: el arreglo de Cargo Ships). Un mod no puede leer el chat de otro y una partida de `--test-scenario` no guarda, así que la línea una vez por jugador la prueba `test/gate_freeplay_test.lua`.

Resultado del 20 dic 2026 (v0.15.3, Factorio 2.1.25): **23/23**, en unos 40 s.

## Subir

La clave de la API se saca en [factorio.com/profile](https://factorio.com/profile) («API keys», con los permisos del portal de mods) y se guarda **solo** en `~/.config/factorio/mod-portal-api-key` (`chmod 600`) o en `$FACTORIO_API_KEY`. `publish.py` nunca la escribe en pantalla ni en ningún sitio.

```sh
python3 tools/publish.py publish --dry-run   # enseña qué mandaría, sin mandar nada
python3 tools/publish.py publish             # primera vez: crea el mod con el zip y la descripción
python3 tools/publish.py details             # la ficha: título, resumen, descripción, categoría, etiquetas, licencia
python3 tools/publish.py images              # la galería de marketing/portal/gallery.md, en orden
python3 tools/publish.py upload              # cada versión nueva, después
```

- `publish` y `upload` **vuelven a empaquetar siempre** (el zip es el mismo byte a byte con los mismos archivos), para no subir un zip viejo de `dist/` con el mismo número de versión, y no mandan nada si hay cambios sin commit en `mod/the-old-company/` (con `--dry-run` solo avisan).

- APIs de la wiki: [Mod publish](https://wiki.factorio.com/Mod_publish_API) (`init_publish` y luego el zip con `description`, `category`, `license`, `source_url`), [Mod upload](https://wiki.factorio.com/Mod_upload_API) (`releases/init_upload`), [Mod details](https://wiki.factorio.com/Mod_details_API) (`edit_details`) y [Mod images](https://wiki.factorio.com/Mod_images_API) (`images/add`, la imagen, `images/edit` con los id en orden).
- **La miniatura** del portal es el `thumbnail.png` del zip: la API de imágenes no tiene llamada para ella. La galería no lleva pies: la API no los acepta; están en `gallery.md` para posts y textos alternativos.
- Solo la biblioteca estándar de Python.

## Los textos

En [marketing/portal/](../marketing/portal/): `summary.txt` (la descripción de `info.json`, 407 caracteres de 500), `description.md` (la página) y `gallery.md` (tres imágenes, todas capturas del juego: el petrolero en Saint Orrin, el carbonero en el cargadero y un tren en Grindle Row Halt, captura nueva de 0.15.3). Desde 0.15.3 ninguna enseña los siete sprites repintados con Gemini (por las normas de la comunidad, arriba): fuera el key art (la casa de bombas del acto I) y la primera ruina con la guía; fuera también las capturas viejas de 960 px del tren y de la pregunta del horno, con un rótulo de depuración en el minimapa. Copia en castellano, solo de referencia, en [marketing/es/portal/](../marketing/es/portal/): el portal tiene una sola descripción.

## Orden para publicar

1. `python3 -m tools.factorio.e2e_package` en verde.
2. `publish`, luego `details` y `images`.
3. Mirar la ficha en el navegador; cambiar textos en `marketing/portal/` y repetir `details`.
4. Cada versión nueva: subir `info.json` y `changelog.txt`, `e2e_package`, `upload`.

**Pendiente:** nada se ha subido. Lo sube Jorge (o Claude cuando él lo diga).
