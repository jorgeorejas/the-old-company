# Kit de marketing de The Old Company

**Decidido (17 dic 2026, Jorge):** «en el repo, en README y docs, vayamos documentando y generando materiales del proceso de creación, artwork, marketing y demás». Esta carpeta es la parte de marketing: textos para jugadores en inglés y en español, imágenes y guiones. Nada de aquí está publicado.

Lo que no se ha confirmado va como **apuesta**, igual que en [docs/](../docs/README.md). Todo el kit es apuesta de Claude (17 dic 2026) hasta que Jorge lo revise.

![key art](key-art.jpg)

## Índice

| Pieza | Inglés | Español |
| --- | --- | --- |
| Logline, pitch de 50 palabras y puntos fuertes | [en/copy.md](en/copy.md) | [es/copy.md](es/copy.md) |
| Descripción larga para el portal de mods (markdown, ~300 palabras) | [en/mod-portal.md](en/mod-portal.md) | [es/mod-portal.md](es/mod-portal.md) |
| Ficha del portal de mods lista para subir: resumen, página y galería (la sube `tools/publish.py`; [docs/publicar.md](../docs/publicar.md)) | [portal/](portal/) | [es/portal/](es/portal/) (solo referencia) |
| Preguntas frecuentes (pacífico, Space Age, multijugador, otros mods) | [en/faq.md](en/faq.md) | [es/faq.md](es/faq.md) |
| Changelog en el formato de Factorio | [mod/the-old-company/changelog.txt](../mod/the-old-company/changelog.txt) (el que enseña el juego) | [es/changelog.txt](es/changelog.txt) |
| Posts para r/factorio, Bluesky/X y uno en español (borradores con la voz de Jorge) | [social.md](social.md) | [social.md](social.md) |
| Guion gráfico de un tráiler de 60 s con planos que sacan nuestras herramientas | [trailer.md](trailer.md) | [trailer.md](trailer.md) |
| Anuncio de la v0.15.4: hilo del foro, post de r/factorio, mensaje para canales de vídeo, plan de publicación, imagen principal, GIF y capturas (borradores, nada publicado) | [launch/](launch/README.md) | — |

| Imagen | Tamaño | Para qué |
| --- | --- | --- |
| [key-art.jpg](key-art.jpg) | 1920 × 1080 | Cabecera, post, portada de vídeo |
| [banner.jpg](banner.jpg) | 1280 × 720 (16:9) | Galería del portal de mods |
| [mod/the-old-company/thumbnail.png](../mod/the-old-company/thumbnail.png) | 144 × 144 | Miniatura del mod: Factorio la enseña en la lista de mods y el portal en su ficha |
| [scenarios/the-old-company/image.png](../mod/the-old-company/scenarios/the-old-company/image.png) | 1920 × 1080 | Imagen del escenario: Nuevo juego la enseña junto a «The Old Company» |

![banner](banner.jpg) ![thumbnail](../mod/the-old-company/thumbnail.png)

## Cómo se hacen las imágenes

```sh
python3 marketing/make_visuals.py
```

Regenera las cuatro imágenes en unos segundos; la miniatura y la imagen del escenario las hace [keyart/finalise.py](keyart/finalise.py) ([abajo](#imagen-del-escenario-y-miniatura)). Pide Pillow y las fuentes que trae macOS: DIN Condensed Bold (título, como un rótulo de la Compañía), Charter Italic (logline y cita) y Avenir Next Condensed (rótulos pequeños). Colores de los bocetos ([arte.md](../docs/arte.md)): panel `#16191c` y rojo minio `#d9472b`.

- **Nada generado por IA.** Jorge rechazó las imágenes isométricas generadas por IA para los sprites («espantosos», [arte.md](../docs/arte.md)); el kit sigue la misma regla. Fondos: capturas reales de la partida. Miniatura e imagen del escenario: capturas reales del cliente (hasta 0.15.0 la miniatura era nuestro sprite del lavadero). Cita del banner: el icono `relay-radio.png` y la primera frase de la radio (m1).
- **Fondos** (`source/`, 1920 × 1200, JPG): ruinas del acto I despiertas, dibujadas sin ventana y sin sonido el 17 dic 2026 sobre v0.9.5:

  ```sh
  python3 -m tools.factorio screens pumphouse-after --keep   # arranca el servidor y despierta las ruinas
  python3 -m tools.factorio screens --keep --at kpA=-1210,-72@1.75 --at klB=-483,-529@1.75
  python3 -m tools.factorio stop
  ```

  `kpA` es [source/pumphouse-awake.jpg](source/pumphouse-awake.jpg) (key art) y `klB`, [source/limekilns-awake.jpg](source/limekilns-awake.jpg) (banner). La cámara está desplazada para dejar sitio al texto a la izquierda. Las copias de 960 px que deja la herramienta en `art/screens/<rama>/` se borraron: no se usan.
- El dibujo sin ventana no pinta luces, humo ni transiciones del suelo. Con un cliente quedaría mejor, pero abre una ventana y solo se puede si Jorge no está jugando ([herramientas.md](../docs/herramientas.md)).
- Los gráficos de Factorio que aparecen dentro de una captura (suelo, postes, tuberías) son parte de una foto de la partida, igual que las de `art/screens/`; ningún archivo gráfico de Factorio entra en el repo.

## Imagen del escenario y miniatura

**Apuesta (20 dic 2026, Claude):** las dos salen de capturas reales del cliente de Factorio (`game.take_screenshot`, sin interfaz, sin Alt, sin sonido), con el rótulo «THE OLD COMPANY» en el estilo de los letreros de la Compañía. Las eligió un juez a ciegas; qué se probó y por qué: [arte.md](../docs/arte.md#imagen-del-escenario-y-miniatura-del-mod-v0150-20-dic-2026-claude).

```sh
python3 marketing/keyart/finalise.py                  # las dos
python3 marketing/keyart/finalise.py --tanker RUTA    # la imagen desde otra captura de 1920 × 1080
```

- **Imagen del escenario**, 1920 × 1080: el petrolero en el pantalán de Saint Orrin (acto III, zoom 1), con color, viñeta y el rótulo abajo a la derecha. Se guarda con 256 colores (octree con difuminado): 0,8 MB en vez de 3,4 MB sin pérdida. Fuente: la captura sin pérdida del 20 dic 2026 (rama `tanker`, PR 59), de 4,2 MB, que no está en git. Si se deja en `keyart/src/orrin-quay-tanker_z1.png`, sale el mismo fichero byte a byte; si no, el script usa su copia en JPG, [art/screens/tanker/orrin-quay-tanker_z1.jpg](../art/screens/tanker/orrin-quay-tanker_z1.jpg), lo avisa, y la imagen solo cambia por el ruido del JPG.
- **Miniatura**, 144 × 144: la proa del carbonero cargado de carbón, el rótulo y el marco minio, reducida desde 512 × 512. Fuente: [keyart/src/staithe-collier-loaded_z1-bow.png](keyart/src/staithe-collier-loaded_z1-bow.png), el recorte de 512 × 512 (caja 864,60,1376,572) de la captura sin pérdida del 19 dic 2026 (rama `ships`) cuya copia en JPG es `art/screens/ships/staithe-collier-loaded_z1.jpg`.
- [keyart/compose.py](keyart/compose.py) tiene el color, la viñeta y el rótulo: esmalte `#16191c`, borde minio `#d9472b` con pernos, letras `#d9ccb3` (`lib.LETTER`) en DIN Condensed Bold, dibujado a 3× y reducido.
- Las otras candidatas (el cargadero a zoom 0,5, el lavadero de noche, la plataforma del cohete, la miniatura del petrolero) y sus capturas en bruto (unos 200 MB) se quedaron fuera del repo. `make_visuals.py` ya no dibuja estas dos imágenes: llama a `finalise.py`.

## El changelog

`mod/the-old-company/changelog.txt` sigue el formato de Factorio: separador de 99 guiones, `Version:`, `Date:`, categorías con dos espacios (`Features`, `Bugfixes`, `Changes`…) y entradas con `    - `. El juego lo enseña en la ficha del mod. Sale de la tabla «Historial de versiones» de [prototipo.md](../docs/prototipo.md), completada con los mensajes de commit que suben la versión en `info.json` (0.5.1, 0.5.3–0.5.11 por separado, 0.6.0, que la tabla junta o no lista). Faltan 0.3.x (antes de que el mod cargara en 2.1) y 0.7.1 (solo una mezcla de ramas). Ojo: 0.9.2 y 0.9.3 salen de la tabla, pero ningún commit los puso en `info.json`: el PR 36 pasó de 0.9.1 a 0.9.4.

**Pendiente:** cada PR que suba la versión añade su entrada aquí y en [es/changelog.txt](es/changelog.txt), igual que en la tabla de prototipo.md.

## De dónde sale cada dato

Nada de los textos está inventado; si algo cambia en el juego, cambia aquí.

| Dato | Fuente |
| --- | --- |
| Actos I a IV, récords y epílogo jugables; primera versión publicable, 0.15.0 | [prototipo.md](../docs/prototipo.md) |
| «Treinta años» | Radio m4 y m15 (`locale/en/radio.cfg`) |
| Ruinas: ratón, 60 s al ritmo, sin planos dentro, pistas a 10 y 20 min (desde v0.9.6) | [ruinas.md](../docs/ruinas.md), «Reglas comunes» |
| Morwen Hale, relé siete, habla de gente y no de mecánicas | [radio.md](../docs/radio.md) |
| Pueblos, Confianza, tablón de obras, puente de Emsbach | [prototipo.md](../docs/prototipo.md), acto II |
| Llaves: Railway, Elevated rail, Circuit network | [arbol.md](../docs/arbol.md) |
| Pacífico | `control.lua` (`peaceful_mode`); [prd.md](../docs/prd.md), «Fuera de alcance» |
| Space Age opcional; caducidad solo con Space Age (pan 30 min, conservas 3 h) | `info.json` (`? space-age`); [prototipo.md](../docs/prototipo.md) |
| Multijugador: marcado compatible, fuera de alcance | `scenarios/the-old-company/description.json`; [prd.md](../docs/prd.md) |
| Otros mods: los que añaden recetas o tecnologías se saltan las llaves | [mods.md](../docs/mods.md), «Reglas» |
| ~36 h de arco | [docs/README.md](../docs/README.md), decisión 4 |
| Sprites propios | [arte.md](../docs/arte.md), «Hecho» |
| Guía de inicio, «1 de 8», flecha a más de 40 casillas | [prototipo.md](../docs/prototipo.md) |
| Citas de la radio | `mod/the-old-company/locale/{en,es-ES}/radio.cfg`, tal cual |

## Apuestas y pendientes

- **Apuesta:** el texto evita los giros de la radio (el canal en directo, dónde está el relé 7): son la sorpresa del juego.
- **Apuesta:** se presenta como «story scenario» / «escenario con historia», porque así se juega (Un jugador > Nuevo juego > Escenarios de mods > The Old Company).
- **Publicar en el portal:** Jorge lo pidió el 20 dic 2026 y delegó licencia y ficha; la ficha está en [portal/](portal/) y dice que está hecho con Claude Code y que siete sprites del acto I son maquetas de Blender repintadas con IA (apuesta, [docs/publicar.md](../docs/publicar.md)). Aún no se ha subido.
- **Pendiente, decide Jorge:** si los posts cuentan que el código lo escribe Claude Code y que los sprites se repintan con Vertex AI ([social.md](social.md)).
- **Pendiente:** capturas del acto II (Grindle Row, Low Kessick, pozo Maestro) para la galería y el tráiler.
- **Hecho (0.15.0):** el título de `info.json` es «The Old Company» y su descripción dice qué elegir; ya no dice «prototype».
