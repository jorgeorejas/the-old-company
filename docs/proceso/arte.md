# Making-of del arte

Galería de todo lo que dibuja el mod y de cómo se llegó a cada pieza: maquetas, tomas, opciones descartadas y lo que se rechazó. Las reglas del arte y el flujo de trabajo están en [docs/arte.md](../arte.md) y el estilo de los iconos en [art/icons/STYLE.md](../../art/icons/STYLE.md); aquí no se repiten, solo se enseñan.

Todo lo que sale aquí es nuestro: los gráficos del mod (`mod/the-old-company/graphics/`), los archivos de trabajo de `art/` y versiones anteriores sacadas del historial de git. Los gráficos de Factorio que se usaron como referencia no se suben (`.gitignore`), así que no aparecen.

Las hojas de esta página las hace `python3 art/proceso/hojas.py` (Pillow, sin IA) y quedan en [art/proceso/](../../art/proceso/). Si cambia un sprite o un icono, se vuelve a ejecutar.

## Lo que lleva el mod

### Sprites del mapa

Siete edificios con sprite propio, cada uno con su sombra aparte. Tamaño del archivo, 64 px por casilla.

![Sprites del mapa](../../art/proceso/sprites-sheet.png)

| Pieza | Archivo | Toma | Commit |
| --- | --- | --- | --- |
| Lavadero | `entity/coal-washery.png` | Vertex 4 sobre la 2.ª maqueta | 51509fe |
| Horno de cal | `entity/lime-kiln.png` | Vertex 4 sobre la base redonda | 543c39b |
| Caldera de la Compañía | `entity/company-boiler.png` | Vertex 1 | 468e2bd |
| Pozo inundado | `entity/flooded-shaft.png` | Vertex 1 | 468e2bd |
| Bocamina | `entity/pithead.png` | Vertex 2 | 468e2bd |
| Vagoneta | `entity/incline-tub.png` | Vertex 2 | 468e2bd |
| Escombrera | `entity/spoil-heap.png` | Vertex 2 | 468e2bd |

La caldera solo cambia mirando al norte (el script la pone siempre así); el pozo inundado oculta la ventana de fluido del tanque (PR 17).

### Iconos y tecnologías

Diecisiete iconos de 64 px y dos tecnologías de 256 px.

![Iconos del mod](../../art/proceso/icons-sheet.png)

- **Acto I** (lavadero, carbón lavado, horno de cal, ladrillos, caldera, pozo, bocamina, carbonera, vagoneta, escombrera, caja de archivo) y las dos tecnologías: `art/icons/make.sh` con Vertex, dos tomas por icono, y `art/icons/key.py` para quitar el magenta y encajar a 64 o 256 (7c4f177, en el mod desde 2c019b4, v0.3.2).
- **Radio**: el icono del botón de la barra, mismo flujo (35aee57).
- **Acto II** (tablón de obras, huerto, grano, pan, conservas): llegaron con el PR 33 (77fe7b4). Son planos, sin el render de STYLE.md, y el repo no guarda el script que los hizo. El sprite propio del huerto y del tablón sigue **pendiente** ([prototipo.md](../prototipo.md)).

### El plano del Valle

La pantalla de llegada enseña un plano antiguo de la Compañía, en inglés y en español. Lo dibuja `art/map/valley_map.py`: lee la vista previa de alturas del mapa elegido (Nauvis, semilla 8960000), la redibuja como tinta sobre papel y escribe los nombres desde los archivos de idioma del mod (28362fe, v0.9.0).

![Plano del Valle, español](../../mod/the-old-company/graphics/gui/valley-map-es.png)

Versión inglesa: [valley-map-en.png](../../mod/the-old-company/graphics/gui/valley-map-en.png).

## Cómo se hizo cada pieza

El camino de un sprite: maqueta en Blender (`art/blender/<pieza>.py` sobre `studio.py`) → `make_sprite.py` la estira ×√2 y saca la sombra → `repaint.py` la repinta con Vertex sobre magenta, con el lavadero y el horno ya aprobados como referencia de estilo (y sprites del juego base como referencia extra, que no se suben) → cada toma se recorta a la silueta exacta de la maqueta → se elige una y entra en el mod. Por eso todas las tomas de una pieza tienen el mismo contorno y la misma sombra.

Archivos de trabajo de cada pieza en `art/<pieza>/`:

- `render.png`, `render-shadow.png`: salida de Blender sin estirar.
- `blender.png`, `blender-shadow.png`, `blender-preview.png`: la maqueta estirada, su sombra y la vista previa sobre tierra.
- `vertex-N.png`, `vertex-N-preview.png`: las tomas repintadas.

### Lavadero

La primera pieza hecha así (PR 2). Seis tomas sobre dos maquetas: la primera tenía un remate redondo provisional en la chimenea; la segunda lleva una olla de hierro (21afb48). La toma 2 entró en el mod en v0.3.1; la 4, hecha con la 2 como referencia extra, la sustituyó porque «su olla se lee como una olla de hierro hueca con una banda oxidada» (mensaje de 51509fe). [arte.md](../arte.md) apunta la «variante 2 elegida por Jorge»; la 4 se pidió para que se pareciera a la 2 con la chimenea nueva.

![Lavadero: maquetas y tomas](../../art/proceso/washery-variants.png)

### Horno de cal

La base empezó cuadrada (d05d0e4, v0.5.9, primero con la maqueta tal cual en el mod). De tres tomas, la 1 y la 3 convirtieron el horno en una torre redonda; la 2 respetó la base y entró en el mod (09c3e71). Después se rehízo la base redonda en Blender para que encajara con lo que pintaba Vertex (c38d242), y de dos tomas nuevas con la 3 como referencia entró la 4 (543c39b), recortada a la silueta erosionada 1 px para que no quedaran esquinas oscuras ni borde magenta.

![Horno de cal: base cuadrada y redonda](../../art/proceso/limekiln-variants.png)

### Ruinas del acto I

Caldera, pozo inundado, bocamina, vagoneta y escombrera: primero entraron las maquetas tal cual (ef03035, v0.5.11) y luego el repintado, tres tomas cada una y cinco la escombrera (468e2bd, PR 17). Las elegidas se limpiaron de borde magenta; en algunas tomas descartadas aún se ve.

![Ruinas del acto I: caldera, pozo, bocamina](../../art/proceso/ruins-takes.png)

![Ruinas pequeñas: vagoneta y escombrera](../../art/proceso/ruins-small-takes.png)

<img src="../../art/docs/de-maqueta-a-partida.png" width="420" alt="Caldera, pozo, bocamina y vagoneta: maqueta, toma elegida y captura">

_De la maqueta a la partida: caldera, pozo inundado, bocamina y vagoneta como maqueta de Blender, toma elegida (en rojo) y recorte de una captura real a zoom 3 (v0.5.11). En el pozo, el icono de fluido del juego tapa el centro. La hace `python3 art/docs/make.py`._

Fallo conocido: Vertex convirtió el tablón de la escombrera en rocas en todas las tomas.

### Iconos: opciones de edificio y contenedor

Tras la primera tanda de iconos se estudiaron los iconos oficiales de edificios y cofres (las reglas quedaron en la sección «Iconos de edificios y contenedores» de [STYLE.md](../../art/icons/STYLE.md)) y se hicieron opciones nuevas para el lavadero y la bocamina (0a3ea26). Entraron la opción a del lavadero y la c de la bocamina (6066641, v0.3.3). Los textos que se mandaron a Vertex para cada opción están en [art/icons/make.sh](../../art/icons/make.sh) (`opt-coal-washery-a`, `opt-pithead-c`, …).

![Opciones de icono](../../art/proceso/icon-options.png)

### Letreros de la Compañía (v0.14.5, tercera pasada)

Tres maquetas en Blender (`art/blender/sign.py`): un tablón esmaltado oscuro con el borde rojo minio y un filete crema sobre dos postes de hierro con zapata de piedra, una chapa más baja igual, y una placa de bronce con el borde verdín en un poste. Cámara de `studio.py` (3/4, 64 px por casilla, ×√2) y pasada de sombra; `make_signs.py` saca cada ancho (tablón de 3 a 10, chapa de 2 a 10) en `graphics/entity/signs/`. La cara se deja lisa: las letras las pone el juego encima, con su letra. Vista previa: `art/sign/preview.png`. Sustituye a la chapa dibujada en código (`art/sprites/draw_sign.py`), que queda solo para las partidas viejas ([arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)).

### Atrezo de la Compañía (v0.14.5, cuarta pasada)

Maquetas en Blender (`art/blender/props.py`) con la cámara y la luz de los letreros: barcos (casco negro, cubierta de madera, puente, chimenea; el carbonero con escotillas y una pila de mineral por bodega), esfera de instrumento en un pilar, lámpara de hierro con cristal (el color lo pone el juego), marco de palancas de 1 a 6 con palancas echadas o atrás, tablero de estaciones con cinco cristales, boca de pozo con brocal, zapatas de hormigón con pernos, rollo de cable y chapa de número. `make_props.py` las saca con su sombra en `graphics/entity/props/` y escribe `prototypes/props_list.lua`. Vista previa: `art/props/preview.png` ([arte.md](../arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude)).

### Barcos (v0.14.7, quinta pasada)

Jorge: «los barcos hay que mejorarlos o usar el mod de barcos que ya existe». Antes de tocar nada, una investigación sin tocar el repositorio: las licencias y los ficheros de Cargo Ships (`cargo-ships` GPLv3, `cargo-ships-graphics` LGPLv3, 83 MB), el fotograma 0 de su carbonero y su petrolero (para mirarlo, nunca para copiarlo) y nuestro `props.py`. Salió mejorar los nuestros ([decisiones.md](../decisiones.md#19-dic-2026-apuestas-delegadas-v0147)).

El casco se levanta de secciones (y, media manga, altura de cubierta) de popa a proa en vez de extruir un contorno plano: así salen el arrufo, el castillo y la toldilla (una sección doble en cada escalón hace el mamparo), y el casco empieza en la flotación. La chapa es una textura de ladrillo muy alargada con las juntas en relieve, y el óxido, ruido apretado en horizontal y estirado en vertical. La espuma es una tercera pasada del mismo render, con la misma cámara, solo de unos anillos alrededor de la flotación: sale como sprite propio del mismo tamaño. Tres vueltas de render a 8 muestras (40 s cada una) antes de la definitiva a 48 (6 min los dos barcos, con 4 hilos): la primera tenía la popa como un bloque negro de dos casillas (se bajó el francobordo y los escalones) y la espuma demasiado ancha y borrosa; en la partida, el mineral de las dos bodegas de proa no salía (quedaba debajo del casco por el orden de dibujo de su capa) y el montón redondo parecía una tarta.

![Los barcos de la cuarta pasada (0.14.5, a la izquierda) y los de la quinta (0.14.7), a la misma escala](../../art/proceso/ships-before-after.jpg)

| Antes (0.14.5) | Ahora (0.14.7) |
| --- | --- |
| ![El carbonero en el cargadero, antes](../../art/screens/maptext/a3-staithe-collier-after.jpg) | ![El carbonero cargado en el cargadero](../../art/screens/ships/staithe-collier-loaded_z05.jpg) |
| ![El muelle de Saint Orrin, antes](../../art/screens/maptext/a3-orrin-quay-tanks-after.jpg) | ![El petrolero en el muelle de Saint Orrin](../../art/screens/ships/orrin-quay-tanker_z05.jpg) |

### Imagen del escenario y cartel (v0.15.0)

Para la primera versión publicable. La imagen que Factorio enseña junto al escenario en Nuevo juego era un recorte cenital del lavadero, cortado por los bordes sobre un marrón plano, y la misma en los dos escenarios: parecía de relleno. El cartel y el banner del portal cambian la línea de estado: de «Prototype · Acts I–II playable · Peaceful» a «Four acts and an epilogue · Peaceful · Space Age optional».

Primer intento: el cargadero del acto III con un carbonero cargado (`art/screens/ships/staithe-collier-loaded_z05.jpg`) con el título en el panel oscuro, dibujado a 3× y reducido a 480 × 270. Jorge lo vio borroso: el panel de Nuevo juego lo enseña a unos 1.630 px de ancho en su pantalla Retina, más de tres veces su tamaño (las del juego base miden 2048 × 1152).

Segundo, el que va en 0.15.0: el petrolero en el pantalán de Saint Orrin a 1920 × 1080, el tamaño nativo de la captura, con el rótulo de la Compañía. La miniatura (144 × 144) también cambia: el lavadero sobre el panel oscuro no se leía a 72 px; ahora es la proa del carbonero con el rótulo. Las dos las eligió un juez a ciegas entre capturas reales del cliente ([arte.md](../arte.md#imagen-del-escenario-y-miniatura-del-mod-v0150-20-dic-2026-claude)); las hace `marketing/keyart/finalise.py`.

| | Antes | Primer intento (480 × 270) | Ahora (0.15.0) |
| --- | --- | --- | --- |
| Imagen del escenario | ![La imagen del escenario en 0.14](../../art/proceso/scenario-image-0.14.png) | ![El cargadero con el título, 480 × 270](../../art/proceso/scenario-image-0.15-480.png) | ![El petrolero en el pantalán de Saint Orrin con el rótulo de la Compañía](../../mod/the-old-company/scenarios/the-old-company/image.png) |
| Miniatura | ![La miniatura en 0.14: el lavadero](../../art/proceso/thumbnail-0.14.png) | — | ![La miniatura: la proa del carbonero con el rótulo](../../mod/the-old-company/thumbnail.png) |

## Antes y después

El prototipo v0.3 (5cc5efd, PR 1) traía otro arte. El sprite del lavadero era la imagen isométrica generada por IA que se rechazó, y su icono era esa misma imagen encogida. Los demás iconos y las dos tecnologías salían de `art/sprites/draw_icons.py`: polígonos con contorno, dibujados con Pillow. Todo eso se sustituyó en el mismo día (15 dic 2026).

![Antes y después](../../art/proceso/before-after.png)

En la partida, con capturas de un cliente real, la casa de bombas de Ermita antes y después de los sprites propios:

| Antes: piezas de Factorio (v0.5.9, 8c88d7b) | Después: sprites propios (v0.5.11, 468e2bd) |
| --- | --- |
| <img src="../../art/screens/factorio-screens/pumphouse-before.png" width="400" alt="Casa de bombas con la caldera y el depósito de Factorio"> | <img src="../../art/screens/act1-ruins/pumphouse-before.png" width="400" alt="Casa de bombas con la caldera de la Compañía y el pozo inundado"> |

_La caldera y el depósito de Factorio pasan a ser la caldera de la Compañía y el pozo inundado. Las dos capturas son del terreno de desierto anterior a Nauvis. La veta profunda que se ve a la derecha no tiene que ver con el arte: en la captura de la v0.5.11 ya está en el mapa._

Nota (18 dic 2026): esta tabla enseñaba antes los pares `act1-ruins/*-before` y `*-after` como «sprites vainilla / sprites propios». No lo son: son la misma ruina dormida y despierta, con los mismos sprites, y en el lavadero y el plano inclinado se ven iguales. En esas capturas el hueco 3×3 del lavadero está vacío, así que su sprite no sale.

Primeros planos: [caldera del lavadero](../../art/screens/act1-ruins/washery-boiler-close.png), [bocamina](../../art/screens/act1-ruins/washery-pithead-close.png), [pozo inundado](../../art/screens/act1-ruins/pumphouse-shaft-close.png), [vagoneta](../../art/screens/act1-ruins/incline-tub-close.png).

## Lo que se rechazó

- **Imágenes isométricas generadas por IA** (ElevenLabs). Jorge las llamó «espantosos» (15 dic 2026, hilo de sprites); ver [arte.md](../arte.md) y [decisiones.md](../decisiones.md). Lo que quedó en el repo de ese camino es el lavadero de v0.3 de la sección anterior. De ahí sale la regla de esta página: el material de proceso y de promoción se hace con capturas de la partida y con nuestros sprites, nunca con imágenes generadas.
- **Piezas del juego base tal cual.** Las ruinas usaban los sprites de Factorio hasta el PR 17; las capturas de «antes» los enseñan.
- **Primera tanda de iconos del lavadero y la bocamina.** El lavadero era el edificio entero en pequeño y la bocamina una caja como el cofre de hierro; se cambiaron tras el estudio de [STYLE.md](../../art/icons/STYLE.md) (ver las opciones de arriba).
- **Tomas que cambian la forma.** El horno de cal hecho torre (tomas 1 y 3) y el tablón de la escombrera hecho rocas.

## Pendiente

- Sprites propios del huerto y del tablón de obras, y que los iconos del acto II pasen por el mismo flujo que los del acto I.
- La caldera de la Compañía solo tiene imagen mirando al norte.
