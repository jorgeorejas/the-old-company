# Arte y sprites

**Decidido (15 dic 2026, Jorge en el hilo de sprites):** sprites con piezas propias, tomando como base hornos, tanques, chimeneas y tuberías de Factorio. Nada de piezas del juego base tal cual ni de imágenes isométricas generadas por IA (ElevenLabs, rechazado: «espantosos»).

## Flujo

1. **Blender** (`art/blender/*.py`, bpy por pip): geometría, cámara y sombra. Cámara ortográfica a 45° y luego estirada ×√2 en vertical = 64 px por casilla, como la vista 3/4 de Factorio; pasada de sombra con shadow catcher.
2. **Vertex AI** (Gemini imagen, en local) para repintar o texturas: `gemini-3-pro-image` para piezas finales, `gemini-3.1-flash-image` para iterar. Sin fondo transparente: se pide fondo liso y se recorta con la máscara alfa de Blender (`art/blender/repaint.py`; deja un borde magenta de 1 px que hay que limpiar). Configuración y uso de `vertex-gen.sh`: [más abajo](#vertex-ai).
3. Iconos dibujados en código en `art/sprites/` y `art/icons/`.

<img src="../art/docs/de-maqueta-a-partida.png" width="420" alt="Caldera, pozo, bocamina y vagoneta: maqueta, toma elegida y captura">

_El flujo en cuatro piezas del acto I: maqueta de Blender, toma de Vertex elegida (en rojo) y cómo se ve en la partida (recorte de una captura real a zoom 3, v0.5.11). El lavadero y el horno de cal no salen enteros en ninguna captura, así que no están._

Los gráficos de Factorio solo se usan como referencia de estilo y escala y **nunca se suben** (`referencias/` está en `.gitignore`).

## Hecho

Galería de todo lo hecho, con las tomas descartadas y el antes y después: [proceso/arte.md](proceso/arte.md).


Lavadero (variante 2 elegida por Jorge), horno de cal redondo, caldera de la Compañía (solo mirando al norte), pozo inundado, bocamina, vagoneta, escombrera, chimenea de hierro, iconos de la radio y de las tecnologías.

![Sprites del mapa que lleva el mod](../art/proceso/sprites-sheet.png)

_Los siete sprites del mapa que lleva el mod, con su sombra y a tamaño del archivo (64 px por casilla), v0.9.5._

### Cómo cambió cada sprite

Cada hoja enseña la maqueta de Blender y las tomas de Vertex en el orden en que se hicieron; la que lleva el mod va en rojo. Las saca `python3 art/docs/make.py`.

![Lavadero: maqueta y tomas](../art/docs/tomas-lavadero.png)

_Lavadero de carbón: tomas 1–3 sobre la 1.ª maqueta (remate redondo) y 4–6 sobre la 2.ª (olla de hierro); en el mod, la 4 (v0.5.0). La 2 fue la primera que entró (v0.3.1)._

![Horno de cal: maqueta y tomas](../art/docs/tomas-horno-cal.png)

_Horno de cal: las tomas 1 y 3 convirtieron la base cuadrada en torre; con la base rehecha redonda entró la 4 (v0.5.9)._

![Caldera de la Compañía: maqueta y tomas](../art/docs/tomas-caldera.png)

_Caldera de la Compañía: tres tomas, en el mod la 1 (v0.5.11). Solo hay imagen mirando al norte._

![Pozo inundado: maqueta y tomas](../art/docs/tomas-pozo.png)

_Pozo inundado: en el mod la 1 (v0.5.11); la 2 y la 3 cambiaron la forma y dejaron borde magenta._

<table>
<tr>
<td width="50%" valign="top"><img src="../art/docs/tomas-bocamina.png" alt="Bocamina: maqueta y tomas"><br><i>Bocamina: en el mod la 2, la única que conserva el montículo de tierra (v0.5.11).</i></td>
<td width="50%" valign="top"><img src="../art/docs/tomas-vagoneta.png" alt="Vagoneta: maqueta y tomas"><br><i>Vagoneta, a 2×: en el mod la 2; la 3 la giró y dejó borde magenta (v0.5.11).</i></td>
</tr>
</table>

![Escombrera: maqueta y tomas](../art/docs/tomas-escombrera.png)

_Escombrera, a 2×: cinco tomas y en todas Vertex convirtió el tablón en rocas (ver «Fallos conocidos»); en el mod la 2 (v0.5.11)._

### Iconos

![Iconos del mod](../art/proceso/icons-sheet.png)

_Los diecisiete iconos del mod y las dos tecnologías, v0.9.5. Los del acto II (tablón de obras, huerto, grano, pan, conservas) son planos: aún no han pasado por el mismo flujo que los del acto I._

## Texto en el mundo: letreros de la Compañía (v0.14.5)

**Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»)** el estilo de los letreros (el tablón esmaltado de la Compañía) y del tablero de estaciones del horno; lo demás de esta sección sigue siendo **apuesta (19 dic 2026, Claude)**. La idea es de Jorge («¿No hay algo tipo carteles?», con el enlace al mod [sign-post](https://mods.factorio.com/mod/sign-post) de Quezler). No dependemos de ese mod: hacemos lo mismo con el panel de texto (`display-panel`) de Factorio 2.x. **Tercera pasada (mismo día)**, con las reglas del líder tras ver las capturas de `cfd8e87` a 1920×1080 ([medidas](#medidas-a-escala-real-19-dic-2026-claude)): los letreros eran rectángulos de una casilla que no se leían como nada, con el nombre 4 a 7 veces más ancho encima, y habían vuelto lecturas en el aire («Levers in use: 4 of 4 · …», «Furnace control: Lit», las cifras bajo las placas).

Hasta v0.14.0, los nombres y avisos del mundo eran letras sueltas en el aire (`rendering.draw_text`). Ahora:

1. **El texto va sobre un letrero que se ve como objeto.** Nada flota suelto. Los nombres van pintados en la cara del letrero y se ven siempre, con Alt o sin él (desde v0.15.1; [abajo](#las-letras-siempre-v0151-20-dic-2026-claude)), y los sitios principales también en el mapa (como el nombre de una parada de tren, que Factorio 2.1 enseña en el mapa y al pasar el ratón, no en el suelo).
2. **Un letrero lleva nombres y avisos fijos, nada más.** Ni cifras, ni recuentos, ni relojes, ni encendido/apagado. El estado va al pasar el ratón (`custom_status`), a las metas, al Ledger, o a un instrumento o icono:

| Qué era texto | Dónde está ahora |
| --- | --- |
| «Levers in use: 4 of 4 · Waiting for the Company timetable» bajo una caja de señales | El marco de palancas (una por palanca, roja y echada la que sostiene una señal) y una **lámpara** junto a él: gris sin prueba, ámbar con una prueba en marcha, roja si la última falló, verde despierta. Las palabras, al pasar el ratón por la caja |
| «T = 94» del mareógrafo y del reloj del telégrafo | Una **esfera con aguja** sobre cada instrumento (0 a la izquierda, 100 a la derecha, una marca roja en T 60, la pleamar de la Compañía); la cifra, al pasar el ratón |
| «Furnace control: Lit» / «Out» | Una **lámpara** en el mando (ámbar y con luz encendido, apagada si no) y su letrero «Furnace control»; «Lit»/«Out», al pasar el ratón por el letrero |
| «Number One gate (shut)», «… (broken)» de obras y viaducto | El letrero dice solo el nombre; «Number One gate: shut», «Thornfell Causeway: broken», al pasar el ratón. La puerta y el hueco se ven solos |
| «Rocket fuel: not researched yet» | Con Alt, sobre el hueco de la casa del combustible, el icono de Rocket fuel tachado (el aviso de señal «deny» del juego); la frase, al pasar el ratón por el hueco |
| «Day shift: 50 [coal]» en la pizarra del Maestro | Al pasar el ratón por la pizarra; con Alt, el icono de lo que pide encima, como el juego marca lo que hace una máquina |
| Cadena y cifra sobre cada placa de récord («Company: 60/min · year 12») | La placa es una **placa de bronce** con el objeto de su cadena en la cara; la cadena, la cifra de la Compañía y la del jugador, al pasar el ratón y en el Ledger; un visto con Alt al batirla |
| «cage» y «winder» del Maestro; «Crude oil» y «Light oil» del muelle | Fuera: la jaula y el torno se nombran al pasar el ratón como cualquier máquina; los tanques ya enseñan con Alt el icono de su fluido |
| Las pistas de una historia («The 6:40 coal, stopped here the day the crossing jammed») | Una **placa de bronce** en un poste con su título en la cara («The 6:40 coal») y la pista entera al pasar el ratón |
| El círculo verde de la zona del apeadero, siempre en el suelo | En el suelo solo al señalar el letrero del apeadero o una parada cerca, o con una parada en la mano (como el alcance de un roboport); en el mapa, siempre |
| Lo que pasa en un momento (palanca de más, una descarga, un plano rechazado) | Texto que sube y se va (`create_local_flying_text`), solo para ese jugador, como antes |

3. **Los letreros son objetos**: maquetas de Blender (`art/blender/sign.py`, renderizadas por `art/blender/make_signs.py` con `studio.py`; sin IA ni repintado), en la vista 3/4 del juego, con su sombra:
   - **Tablón** (`toc-sign-board-<W>[-i]`, de 3 a 10 casillas): esmalte oscuro `#1e2226` con el borde rojo minio y un filete crema, remaches, sobre dos postes de hierro con zapata de piedra; 1 casilla de cara. Para los sitios principales: los que salen en el mapa.
   - **Chapa** (`toc-sign-plate-<W>[-i]`, de 2 a 10): lo mismo, más baja (0,7 de cara, postes más cortos). Nombres pequeños (apeaderos, almacenes, calles) y avisos fijos.
   - `-i`: con un **disco crema** pintado a la izquierda de la cara, donde va el icono (el icono del juego sobre fondo oscuro se perdía).
   - **Placa de bronce** (`toc-sign-plaque-<W>`, de 2 a 10): bronce oscuro con borde verdín sobre dos postes, sin icono; su título en la cara. Las pistas de una historia. La placa de un poste (`toc-sign-plaque`) queda para las placas de récord.
   - Vista previa de todos: [`art/sign/preview.png`](../art/sign/preview.png). El dibujo en código del primer corte (`art/sprites/draw_sign.py`) queda solo para el `toc-sign` de las partidas viejas.
4. **Las letras, con la letra del juego, en la cara del letrero** (`lib.world_text`: `default-game`, con contorno, pergamino, **siempre, con Alt o sin él** desde v0.15.1 (hasta entonces, solo con Alt), del tamaño del mundo). **Un solo tamaño** en todos los letreros (`lib.LETTER_SCALE` = 1,25: unos 14 px de mayúscula a zoom 1 y 7 a zoom 0,5, lo mínimo que se lee de lejos). El rótulo propio del panel está apagado (6 px a cualquier zoom). Cada letrero es **tan ancho como sus palabras, con un 10 % de aire** (`lib.LETTER_ROOM`) y un margen a cada lado: `tools/signs/widths.py` mide cada texto del inglés y el español con la letra del juego (Titillium Web, de la instalación de Factorio) y escribe `scripts/sign_widths.lua`; en el juego se usa la palabra traducida para el primer jugador si ya la hay (cada letra con su ancho) y si no, la más ancha de los dos idiomas. Si no cabe ni en 10 casillas, la letra se achica (como mucho a 0,8 de su tamaño).
5. **Las pistas son placas**: su título en la cara, la pista entera al pasar el ratón ([signs.lua](../mod/the-old-company/scripts/signs.lua): `title`).

- **El letrero** es una copia del panel de texto de Factorio (`data.lua`), de la Compañía: no se mina, no se rompe, no se abre, no se copia ni va en planos, no lleva cables ni tiene receta. No choca con nada. Su icono va en la izquierda de la cara.
- **Dónde se pone:** en tierra, junto a lo que nombra, con toda su planta seca y sin vías, edificios ni otros letreros: si el sitio pedido no vale, la casilla libre más cercana (hasta 14; si es agua abierta, la orilla más cercana, hasta 30). Quita las rocas de su planta y los árboles que lo taparían (dos casillas al sur). Un letrero no choca con nada, así que una vía que se tiende después (la de una obra que reconstruyen los pueblos) le pasaría por encima: al acabar una obra, y en cada actualización del mod, el letrero que tenga una vía debajo se vuelve a poner en la casilla libre más cercana (`lib.signs_off_rails`, v0.14.5; el de la puerta de Number One estaba sobre la vía de su calzada y ahora va al norte de ella). Si el suelo de alrededor aún no está hecho (una partida vieja, lejos de donde se ha ido), se pone donde se pidió y se vuelve a poner al hacerse el suelo. El estrecho («The Gorge») es agua de orilla a orilla: su letrero está en la orilla oeste, junto al extremo de la calzada (`at` en `signs.lua`).
- **El texto del panel** (al pasar el ratón y en el mapa): el panel solo admite texto plano, no claves de idioma. El mod pide la traducción al primer jugador conectado (`request_translation`) y la escribe en los letreros; con ella, también ajusta el ancho del letrero. Al pasar el ratón sale el nombre (y el estado, «Number One gate: shut») en el idioma de cada jugador (`custom_status`).
- **Los objetos de atrezo** ([abajo](#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude)): barcos, esferas, lámparas, marcos de palancas, el tablero de estaciones, la boca del pozo, las zapatas de los huecos.
- **Partidas viejas:** las de antes de 0.14.5 pierden todas las letras del aire y ponen los letreros en el sitio de cada nombre; las del primer corte de los letreros (`cfd8e87`, `world_text` 1) quitan cada letrero y lo vuelven a poner como tablón, chapa o placa; las lecturas se van a su instrumento y los estados a su hover (`lib.migrate_signs`, `signs.lua` `v2`). Las de la tercera pasada (`31d203b`, `world_text` 2) cambian los dibujos planos (contornos, barras, círculos) por su objeto (`lib.migrate_props`) y cada letrero de otro ancho se vuelve a poner.

### Las letras, siempre (v0.15.1, 20 dic 2026, Claude)

**Apuesta (20 dic 2026, Claude, tras Jorge jugando: «los textos de las señales se ven solo con el alt»).** En su captura, el tablón «Ermita Coal Washery» estaba en blanco sin Alt: un tablón esmaltado vacío. Las letras pintadas en un letrero son parte del letrero, como su esmalte, así que **se ven siempre, con Alt o sin él**. El estilo no cambia (el que aprobó Jorge el 19 dic): la letra del juego con contorno, pergamino, del tamaño del mundo, en la cara.

La regla para lo demás que se dibuja con Alt: **letras en un objeto (un tablón, una chapa, una placa, la franja del tablero de estaciones del horno) → siempre; iconos y marcas encima de algo → solo con Alt**, como los iconos de receta del juego, que llenarían la pantalla:

| Qué | Con Alt o siempre |
| --- | --- |
| El nombre en cada letrero (`lib.world_text`, desde `paint` en `lib.lua`) y el título del tablero de estaciones del horno (`act4/furnace.lua`) | Siempre |
| El visto sobre una placa de récord batida (`records.lua`) | Solo con Alt: una marca encima, no algo pintado en la placa |
| Los iconos de lo que pide la pizarra del Maestro (`act2/maestro.lua`) | Solo con Alt: como el juego marca lo que hace una máquina |
| El visto o la cruz de una parada de los pueblos (`act2/village.lua`) | Solo con Alt: del tamaño de los iconos de estado del juego |

De lejos: las letras son del tamaño del mundo, así que menguan con el zoom como el tablón; a zoom 0,25 son unas rayas claras sobre el esmalte, igual que el resto del dibujo. `LuaRendering` de 2.1 no tiene un zoom mínimo ni máximo para un texto, así que no se esconden de lejos; tampoco hace falta. En el mapa siguen los nombres del panel, como antes.

**Partidas viejas:** cada letrero se vuelve a pintar al cargar (`lib.signs_refresh`, como en cada actualización); lo demás pintado con Alt (el título del tablero del horno) se pasa a siempre con `lib.letters_always` (`storage.letters_always`). `e2e_act1` y `e2e_migrate` cuentan como letra suelta cualquier texto del mod que siga solo con Alt.

Capturas sin Alt, 1920×1080, en inglés: [`art/screens/signs-always/`](../art/screens/signs-always/).

**Histórico (v0.14.5 a v0.14.10, 19–20 dic 2026):** las letras de los letreros, solo con Alt, como las etiquetas del juego; sin Alt, cada letrero era un tablón en blanco.

Ocho escenas, antes y después, en [`art/screens/maptext/`](../art/screens/maptext/): antes, la partida de 0.14.0 con su propio mod (960×600, letras en el aire); después, la cuarta pasada a 1920×1080, zoom 1, con Alt, en inglés, reducida a 1280 de ancho. Todas en JPG de menos de 300 KB.

| Escena | Antes (0.14.0) | Después (cuarta pasada) |
| --- | --- | --- |
| Caseta de Halfway Loop: marco de palancas, lámpara y chapas con número | ![Caseta de Halfway Loop: marco de palancas, lámpara y chapas con número, antes](../art/screens/maptext/a3-halfway-loop-lever-tags-before.jpg) | ![Caseta de Halfway Loop: marco de palancas, lámpara y chapas con número, después](../art/screens/maptext/a3-halfway-loop-lever-tags-after.jpg) |
| Mando del horno y tablero de estaciones | ![Mando del horno y tablero de estaciones, antes](../art/screens/maptext/a4-furnace-board-control-before.jpg) | ![Mando del horno y tablero de estaciones, después](../art/screens/maptext/a4-furnace-board-control-after.jpg) |
| El carbonero en el cargadero | ![El carbonero en el cargadero, antes](../art/screens/maptext/a3-staithe-collier-before.jpg) | ![El carbonero en el cargadero, después](../art/screens/maptext/a3-staithe-collier-after.jpg) |
| Tanques del muelle de Saint Orrin | ![Tanques del muelle de Saint Orrin, antes](../art/screens/maptext/a3-orrin-quay-tanks-before.jpg) | ![Tanques del muelle de Saint Orrin, después](../art/screens/maptext/a3-orrin-quay-tanks-after.jpg) |
| Grindle Row | ![Grindle Row, antes](../art/screens/maptext/a3-grindle-village-before.jpg) | ![Grindle Row, después](../art/screens/maptext/a3-grindle-village-after.jpg) |
| Placas de récord de Ermita Halt | ![Placas de récord de Ermita Halt, antes](../art/screens/maptext/a3-ermita-halt-plates-before.jpg) | ![Placas de récord de Ermita Halt, después](../art/screens/maptext/a3-ermita-halt-plates-after.jpg) |
| La vieja plataforma, Rocket fuel sin investigar | ![La vieja plataforma, Rocket fuel sin investigar, antes](../art/screens/maptext/a4-launchpad-not-researched-before.jpg) | ![La vieja plataforma, Rocket fuel sin investigar, después](../art/screens/maptext/a4-launchpad-not-researched-after.jpg) |
| La calzada rota de Thornfell | ![La calzada rota de Thornfell, antes](../art/screens/maptext/a3-thornfell-broken-causeway-before.jpg) | ![La calzada rota de Thornfell, después](../art/screens/maptext/a3-thornfell-broken-causeway-after.jpg) |

Las tandas completas (21 encuadres a 1920×1080, zoom 1 y 0,5, con Alt y sin Alt: `maptext-before`, `maptext-after`, `maptext-v1`, `maptext-v2`, unos 160 MB) se quedaron en la historia de la rama `maptext` (`515b97a`) y no entran en `main`: se rehacen con `screens --res 1920x1080 --full` ([herramientas.md](herramientas.md#capturas)). Tras llevarla encima de v0.14.4, la oficina de dibujo y el hueco de la plataforma y las placas de Number One, en [`art/screens/signs/`](../art/screens/signs/).

En la partida de v0.14.5, ya encima de v0.14.4 (1920×1080 con Alt, en inglés, reducidas a 1280):

| <img src="../art/screens/signs/signs-pad.jpg" width="300" alt="La vieja plataforma con sus letreros"> | <img src="../art/screens/signs/signs-pad-office-gap.jpg" width="300" alt="El hueco tachado y la chapa de la oficina de dibujo"> | <img src="../art/screens/signs/signs-number-one-plates.jpg" width="300" alt="Las placas de Number One y su letrero"> |
|---|---|---|
| _La vieja plataforma removida, a zoom 0,5: tablones «Old launch pad» y «Drawing office» (v0.14.5)_ | _El icono de Rocket fuel tachado sobre el hueco y la chapa de la oficina de dibujo, con el icono del laboratorio (v0.14.5)_ | _Las quince placas de bronce de Number One, su letrero y, 3 casillas más abajo, el de «Number One Works» (v0.14.5)_ |

### Atrezo de la Compañía (cuarta pasada, 19 dic 2026, Claude)

**Apuesta.** El juez a ciegas de las capturas de `31d203b` vio aún dibujos de depuración donde la tercera pasada había quitado el texto: contornos y barras de colores para los barcos, una barra de carga, cajas blancas en los huecos, un rectángulo negro por pozo, cinco puntos por tablero, círculos por lámparas. Cada uno es ahora un **objeto renderizado en Blender** con la misma luz y vista que los letreros (`art/blender/props.py`, `art/blender/make_props.py`; vista previa [`art/props/preview.png`](../art/props/preview.png)). `make_props.py` escribe los PNG en `graphics/entity/props/` y `prototypes/props_list.lua` (tamaño, desplazamiento y puntos de anclaje: el cristal de la lámpara, las bocas de carga); `data.lua` hace con cada uno un sprite `toc-prop-<nombre>` que el script dibuja con `lib.prop`.

| Antes (dibujo plano) | Ahora |
| --- | --- |
| Contorno y barra del carbonero; contorno del petrolero | **Barcos** de casco negro y cubierta de madera, con puente y chimenea (`ship-collier`, `ship-tanker`, a 32 px por casilla); el carbonero enseña **mineral en sus bodegas**: una bodega más por cada cuarto de la carga. **Histórico:** sustituidos en la quinta pasada ([Barcos](#barcos-quinta-pasada-v0147-19-dic-2026-claude)) |
| Barra y número del mareógrafo y del reloj | Una **esfera en su pilar** de hierro (`dial`); la aguja se dibuja encima |
| Caja blanca de un hueco por llenar | Una **zapata de hormigón** con pernos del tamaño del hueco (`footing-3x3`, `footing-2x1`) |
| Rectángulo negro del pozo del Maestro | La **boca del pozo** con su brocal (`shaft`) |
| Rayas de la caja de señales; círculo de la lámpara | Un **marco de palancas** (`leverframe-N`) con una palanca roja por señal (echada o atrás), una **lámpara** de hierro (`lamp`) con su cristal del color del estado, y una **chapa con el número** de cada señal a su lado (`numberplate`) |
| Cinco puntos verdes del tablero de estaciones | Un **tablero** de esmalte con cinco cristales (`stationboard`); el título en su franja de arriba |
| Raya del cable cortado | Un **rollo de cable** al pie (`coil`) |
| Tren fantasma transparente | El tren parado de la historia, **oxidado y opaco** |
| Cuadrado naranja de la ventana de cada casa encendida (Grindle Row, Low Kessick) | El **brillo del cristal** de las lámparas (`glow`), redondo y suave (revisión de v0.14.5) |

- **Avisos que vuelven, sin cifras**: las chapas «Crude oil» y «Light oil» de los tanques del muelle (el juez no veía qué era cada tanque); el icono de Rocket fuel tachado sobre su hueco, ahora **también sin Alt** (es un aviso, como el de sin corriente del juego); la pista del aparato de testigo dice «averiado» en el título.
- **Frases largas al hover**: «Line open to the viaduct» y el aviso del telégrafo pasan a un título corto («To the viaduct», «Company telegraph») y la frase entera al pasar el ratón.
- **Iconos**: los letreros con icono tienen un disco crema para él; la puerta lleva el icono de la puerta, el telégrafo un poste.
- **Al pasar el ratón** (revisión de v0.14.5): todo letrero, del ancho y la clase que sea, se llama «Company sign» («Letrero de la Compañía») en el título de la caja; los prototipos generados (`toc-sign-board-6-i`…) no tenían nombre y la caja decía «Unknown key».

| <img src="../art/screens/signs-review/village-windows-before.png" width="440" alt="Ventanas como cuadrados naranjas"> | <img src="../art/screens/signs-review/village-windows-after.png" width="440" alt="Ventanas con el brillo de las lámparas"> |
|---|---|
| _Grindle Row antes de la revisión: un cuadrado naranja plano en cada ventana (`c68a1c0`)_ | _El brillo redondo del cristal (`glow`), en una partida de 0.14.4 cargada con la revisión de v0.14.5_ |

**Histórico (tercera pasada, `31d203b`, 19 dic 2026, sustituida el mismo día):** dos tamaños de letra (1 en chapa, 1,2 en tablón), letreros con 0,9 casillas de margen; los barcos, lámparas, barras de carga y huecos dibujados con primitivas (`draw_rectangle`, `draw_polygon`, `draw_circle`); el icono de Rocket fuel solo con Alt; las chapas de los tanques quitadas.

### Barcos (quinta pasada, v0.14.7, 19 dic 2026, Claude)

**Apuesta.** Jorge, al ver los barcos de la cuarta pasada: «los barcos hay que mejorarlos o usar el mod de barcos que ya existe». Se mejoran los nuestros en Blender; los dibujos de [Cargo Ships](https://mods.factorio.com/mod/cargo-ships) no se usan, ni por defecto ni cuando el mod esté instalado (por qué, en [decisiones.md](decisiones.md#19-dic-2026-apuestas-delegadas-v0147)). Su fotograma 0 sirvió solo de listón de detalle y de escala, sin copiar nada ni subirlo al repositorio.

Lo que fallaba: se leían como una losa marrón (cubierta lisa, bodegas como rectángulos negros, mástiles como rayas), el «fondo» rojo asomaba por debajo como si el barco flotara encima del mar, el carbonero tenía proporciones de gabarra (16 × 40, 2,5:1) y los dos iban a 32 px por casilla, la mitad que los edificios.

Lo que hay ahora (`art/blender/props.py`, `kind ship`; materiales `plate_mat` y `foam_mat` en `studio.py`):

- **Casco con forma**, sacado de secciones de popa a proa: **arrufo** (la cubierta sube hacia proa y popa), **castillo** a proa y **toldilla** a popa (en el petrolero, también el **puente en medio**), popa de crucero redonda y proa fina. El casco **empieza en la flotación** (z = 0): no asoma nada por debajo del agua, y una franja pintada marca la traca de arriba.
- **Chapa remachada** en el costado y la cubierta (tracas largas con las juntas hundidas), **chorreones de óxido** que bajan por la chapa y **hollín** en lo alto de la chimenea, con la **franja roja de la Compañía**. Castillo y toldilla de madera.
- **Espuma**: un sprite aparte por barco (`ship-collier-wake`, `ship-tanker-wake`), anillos de agua blanca rota por ruido que se apagan hacia fuera, del mismo tamaño y desplazamiento que el barco. `lib.ship` lo dibuja debajo (capa `floor`). Es un lamido fino pegado a la chapa (media casilla): con un anillo de casi una casilla, el barco quieto parecía llevar un contorno de selección (revisión de la quinta pasada).
- **Carbonero, 10 × 40** (era 16 × 40): cuatro **bodegas abiertas** con brazolas y el fondo en sombra, las **tapas de madera y los baos apilados** al lado de estribor (lejos del muelle), dos **palos con su caseta, chigres, crucetas, obenques y dos plumas de carga** cada uno, estay de proa; a popa, la acomodación con portillos, la **caseta del puente con alerones**, la chimenea, dos **botes** con sus pescantes y **ventiladores** de manguera con la boca roja; molinete y cadenas a proa, bitas en la borda.
- **Petrolero, 9 × 28**: **pasarela elevada** de proa a popa (sobre postes, con barandilla), dos **tuberías** a lo largo de la cubierta, el **colector** en medio (tres tubos de banda a banda con bridas y volantes de válvula), **tapas de tanque** por pares y sus respiraderos, el puente en su isla, la casa de máquinas con lumbreras y la chimenea a popa, botes y ventiladores.
- **Mineral en las bodegas**, como antes: una bodega más por cada cuarto de la carga, desde proa (`staithe.fill_bar`). El montón llena el rectángulo de la bodega con terrones encima (era una cúpula redonda que parecía una tarta) y va **en la capa de encima del barco** (`lower-object-above-shadow`): en la misma capa, el juego pinta encima lo que está más al sur, y el mineral de las dos bodegas al norte del centro quedaba tapado por el casco. Al subir el mineral de capa tapaba los palos y las plumas que cruzan las bodegas (en pantalla un palo alto se pinta hacia el norte, sobre la bodega de delante), así que el carbonero lleva un tercer sprite, **la jarcia sola** (`ship-collier-rig`: palos, casetas, plumas y estayes, con el resto del barco como máscara para que lo que tienen delante los siga tapando), que `lib.ship` dibuja encima del mineral (capa `lower-object-overlay`).
- **64 px por casilla** como los edificios y el resto del atrezo (el carbonero, 1088 × 2879 px; el petrolero, 960 × 2111 px, por debajo de 4096: no hace falta partirlos).
- **El atraque del carbonero** (`layout-act3.lua`, `staithe.hull`): 10 casillas, x 2115–2125, con el costado de babor a una casilla de la cabeza del muelle (x 2114); el agua dragada del sitio no cambia. Las anclas de las bodegas salen de `make_props.py` (`props_list.lua`, `hatches`). Partidas viejas: al cargar se quitan los dibujos de barco y mineral de la versión anterior y el barco atracado se vuelve a dibujar donde va ahora (`storage.ships_art` 2, `lib.clear_ships`, `staithe.after_ships`, `quay.after_ships`).

Vista previa: [`art/props/ships.png`](../art/props/ships.png) (carbonero vacío, cargado y petrolero; `make_props.py <python con bpy> 48 ship-collier ship-tanker` la escribe aparte cuando solo se sacan los barcos). `$TOC_BLENDER_THREADS` limita los hilos de Cycles.

| | Antes (cuarta pasada, 0.14.5) | Ahora |
| --- | --- | --- |
| El cargadero con el carbonero | ![El carbonero en el cargadero, antes](../art/screens/maptext/a3-staithe-collier-after.jpg) | ![El carbonero vacío en el cargadero, zoom 0,5](../art/screens/ships/staithe-collier-empty_z05.jpg) |
| Cargado (zoom 0,5 y 1) | — | ![El carbonero cargado, zoom 0,5](../art/screens/ships/staithe-collier-loaded_z05.jpg) ![El carbonero cargado, zoom 1](../art/screens/ships/staithe-collier-loaded_z1.jpg) |
| El muelle de Saint Orrin con el petrolero | ![Tanques del muelle de Saint Orrin, antes](../art/screens/maptext/a3-orrin-quay-tanks-after.jpg) | ![El petrolero en el muelle de Saint Orrin, zoom 0,5](../art/screens/ships/orrin-quay-tanker_z05.jpg) |

Las seis capturas (1920×1080, zoom 1 y 0,5, con Alt, en inglés; JPG de menos de 300 KB) están en [`art/screens/ships/`](../art/screens/ships/).

**Cargo Ships instalado:** su barca suelta cruzaría el mar entre actos. La tecnología `water_transport` (la barca y las vías de agua; las demás del mod la piden) queda apagada en nuestro escenario hasta que se abre el acto III (dependencia opcional `? cargo-ships` en `info.json` y `lib.sea_tech`; desde v0.15.3 en la partida, no en los datos, así que las demás partidas no se tocan); hasta entonces sale bloqueada en el árbol. Sin el mod no cambia nada. Ver [mods-prueba.md](mods-prueba.md#con-cargo-ships).

### Pantalán del petrolero (v0.14.10, 20 dic 2026, Claude)

**Apuesta.** El juez a ciegas de las capturas de la quinta pasada vio el petrolero de Saint Orrin flotando a unas 8 casillas del muelle, sin pantalán ni tubo que lo uniera a tierra, y su cubierta roja desnuda (x 1000–1270, y 300–900 de `orrin-quay-tanker_z1.jpg`). Ahora:

- **Pantalán de la Compañía** (`props.py`, `kind jetty`; `toc-prop-jetty`, 10 × 9,6 casillas a 64 px, capa `floor`): estribo de hormigón en el borde del muelle, caballete de madera sobre pilotes con barandilla roja, cabeza de hormigón con línea de algas, defensas de madera y caucho, cuatro bolardos, una caseta y una caja de mangueras. El tubo del petróleo pesado sale de la boca de la tubería subterránea en el borde, corre sobre caballetes con una válvula de compuerta y sube por la columna del brazo.
- **Brazo de carga** amarillo (brazo interior con su contrapeso, codo, brazo exterior y acoplador), en dos sprites del mismo tamaño y anclaje que el pantalán, en la capa de encima del barco (`lower-object-overlay`): **desplegado** sobre el colector del petrolero mientras está en puerto (`jetty-arm-out`) y **recogido** sobre su columna cuando no (`jetty-arm-stowed`).
- **Losas sobre el tubo enterrado** (`kind trench`; `toc-prop-pipe-trench`, 40 casillas, capa `floor`): una fila de losas de hormigón gastadas con una tapa de registro de hierro y la franja roja de la Compañía cada 10, del tanque de pesado al estribo. Lo que el jugador construya encima las tapa.
- **El petrolero, más cerca** (x 2174–2183, a una casilla de la cabeza; era x 2177–2186, a 9 del muelle) y con el colector en la línea del tubo.
- **Más cubierta en el petrolero:** de cada tubería de carga sale un ramal a cada tapa de tanque con su volante de válvula rojo; entre tapa y tapa, una tapa de limpieza atornillada y un tronco de expansión con su tubo de sondeo; el colector contra incendios rojo a lo largo de cada banda, con un hidrante por tanque; un chigre de amarre a cada extremo de la cubierta de tanques.

Vista previa: [`art/props/tanker-jetty.jpg`](../art/props/tanker-jetty.jpg) (el petrolero a media escala, el pantalán con el brazo recogido y desplegado, las losas). `make_props.py <python con bpy> 48 ship-tanker jetty jetty-arm-stowed jetty-arm-out pipe-trench` los saca. Cómo funciona en el juego: [acto3.md](acto3.md#el-pantalán-del-petrolero-v01410).

| | Antes (v0.14.7) | Ahora |
| --- | --- | --- |
| El muelle con el petrolero (zoom 0,5) | ![El petrolero a 8 casillas del muelle](../art/screens/ships/orrin-quay-tanker_z05.jpg) | ![El petrolero en el pantalán, el tubo desde el tanque de pesado](../art/screens/tanker/orrin-quay-tanker_z05.jpg) |
| El atraque (zoom 1) | ![El petrolero suelto, zoom 1](../art/screens/ships/orrin-quay-tanker_z1.jpg) | ![El brazo de carga desplegado sobre el colector](../art/screens/tanker/orrin-quay-tanker_z1.jpg) |
| Sin petrolero (zoom 0,5 y 1) | — | ![El pantalán con el brazo recogido, zoom 0,5](../art/screens/tanker/orrin-quay-away_z05.jpg) ![El pantalán con el brazo recogido, zoom 1](../art/screens/tanker/orrin-quay-away_z1.jpg) |
| La cubierta y el tubo (zoom 1) | — | ![La cubierta del petrolero con ramales, válvulas y colector contra incendios](../art/screens/tanker/orrin-quay-tanker-deck_z1.jpg) ![Las losas del tubo enterrado, del tanque de pesado al pantalán](../art/screens/tanker/orrin-quay-pipe_z1.jpg) |

Las seis capturas (1920×1080, zoom 1 y 0,5, con Alt, en inglés; JPG de menos de 300 KB) están en [`art/screens/tanker/`](../art/screens/tanker/).

### Imagen del escenario y miniatura del mod (v0.15.0, 20 dic 2026, Claude)

**Apuesta.** Jorge vio borrosa la imagen del escenario en Nuevo juego: era de 480 × 270 y el panel la enseña a unos 1.630 px de ancho en su pantalla Retina (las del juego base miden 2048 × 1152). Ahora las dos imágenes salen de capturas reales del cliente (`game.take_screenshot`, sin interfaz, sin Alt), sin IA y sin ampliar nada:

- **Imagen del escenario** (`scenarios/the-old-company/image.png`, 1920 × 1080, el tamaño nativo de la captura): el petrolero de la Compañía atracado en el pantalán de Saint Orrin (acto III, zoom 1), con el rótulo «THE OLD COMPANY» abajo a la derecha, sobre el agua. PNG de 256 colores, 0,8 MB.
- **Miniatura** (`thumbnail.png`, 144 × 144): la proa del carbonero con la bodega llena de carbón, el mismo rótulo, más grande para que se lea a 144 (letras de unos 11 px), y el marco minio.
- **El rótulo** sigue el estilo de los letreros ([arriba](#texto-en-el-mundo-letreros-de-la-compañía-v0145)): esmalte oscuro `#16191c`, borde minio `#d9472b` con pernos en las esquinas y letras de pergamino (`lib.LETTER`) en DIN Condensed Bold. No parece texto de depuración: es un letrero más de la Compañía.

Las eligió un juez a ciegas entre cuatro imágenes y dos miniaturas (el cargadero con el carbonero, el lavadero de noche, la plataforma del cohete). Lo que dijo del petrolero: la única que hace parar la vista, una forma clara y el agua y la tierra a cada lado; lo flojo, que se lee más como «compañía industrial» que como «ruinas» y que el 40 % de la izquierda es tierra vacía. El lavadero de noche es el más fiel a la premisa («despiertas las ruinas»), pero el encuadre era flojo: queda para una toma más cerrada. Cómo se hacen y de qué capturas: [marketing/README.md](../marketing/README.md#imagen-del-escenario-y-miniatura); el antes y el después, en [proceso/arte.md](proceso/arte.md#imagen-del-escenario-y-cartel-v0150).

### Medidas a escala real (19 dic 2026, Claude)

Con el cliente de capturas a 1920×1080, sin el suavizado 2× (`--no-aa`, la pantalla no lo hace), en inglés, a zoom 1 y 0,5, con Alt y sin Alt (`tools/factorio/lettering_ref.py` y `screens --res --no-alt --locale --full`, ver [herramientas.md](herramientas.md#capturas)).

- **Referencia del juego base** en un mapa liso (escenario `lettering-ref` del mod de pruebas `the-old-company-lettering`): [`art/screens/maptext-ref/measurements.json`](../art/screens/maptext-ref/measurements.json) (las capturas de referencia, en la historia de `maptext`, `915bf94`).
  - El **rótulo del panel de texto** con Alt: letras de **6 px de alto** (la H), 7–8 px con los rasgos de abajo, «Halfway Loop» de 51 px de ancho, sobre una banda oscura. **Igual a zoom 1 que a 0,5**: va en píxeles de pantalla, no crece con el zoom. Una copia del panel de 2×1 o 3×1 (más ancha y con el dibujo escalado) **sigue mostrándolo**, del mismo tamaño y en el mismo sitio: el prototipo no tiene nada para agrandar la letra ([DisplayPanelPrototype](https://lua-api.factorio.com/latest/prototypes/DisplayPanelPrototype.html): solo `max_text_width`, `text_shift`, `text_color`, `background_color`).
  - **Factorio 2.1 no pinta el nombre de una parada de tren en el mundo con Alt**: ni `take_screenshot` con `show_entity_info` ni la vista del jugador lo dibujan. El nombre de una parada sale en el mapa (ajuste de la vista del mapa «Train stop names») y al pasar el ratón. Así que «como el nombre de una parada» quiere decir: en el mapa, no en el suelo.
  - «Mostrar en el mapa» (`display_panel_show_in_chart`) queda puesto en todos los paneles (también en las copias 2×1 y 3×1 y en `toc-sign`), leído de vuelta en el juego ([LuaEntity](https://lua-api.factorio.com/latest/classes/LuaEntity.html#display_panel_show_in_chart)). Una captura no lo puede enseñar: `take_screenshot` solo dibuja el mundo.
  - Lo que sí pinta el juego base con Alt: iconos (receta, fluido, filtros) y el aviso de sin corriente, del tamaño de un icono, sobre la máquina.
- **El estado de `cfd8e87` a esa escala**: los 21 encuadres de `maptext-after` en `art/screens/maptext-v1/` (`_z1_alt`, `_z1`, `_z05_alt`; en la historia de `maptext`, `915bf94`). Las letras de la casa (`lib.world_text`, `scale_with_zoom` apagado) miden unos **11 px de alto por cada punto de escala a zoom 1** (la N de un sitio a 2,2: 25 px; un aviso a 1,3: 16 px; una cifra de placa a 0,9: 11 px) y la mitad a zoom 0,5. El letrero `toc-sign` mide unos 40×14 px a zoom 1: el nombre pintado es de 4 a 7 veces más ancho que la chapa, y sin Alt solo queda un rectángulo oscuro de borde rojo.
- El cliente de capturas de este Mac tiene la interfaz a 0,75 (pantalla de 1512×982 puntos): si el rótulo del panel sigue la escala de la interfaz, en un monitor de 1080p al 100 % mediría unos 8 px de alto. No se pudo comprobar: `custom-ui-scale` no se deja fijar desde el `config.ini`.

**Histórico (segunda revisión de `maptext`, `cfd8e87`, 19 dic 2026, sustituida el mismo día por la tercera pasada):** un letrero de una casilla (`toc-sign`, chapa dibujada en código con `art/sprites/draw_sign.py`) con el nombre pintado encima con Alt a escala 2,2 (sitios principales) o 1,3, mucho más ancho que la chapa; el estado de la Compañía y las lecturas de los instrumentos también en el letrero («Number One gate (shut)», «(broken)», «Furnace control: Lit», «T = 9», «Levers in use: 4 of 4 · Waiting for the Company timetable», «Rocket fuel: not researched yet»); las placas de récord con dos líneas pintadas encima (la cadena y «Company: 60/min · year 12»); la jaula, el torno y los tres tanques con su letrero; el círculo del apeadero siempre en el suelo. A 1080p se leía como texto de depuración.

**Histórico (sustituido en v0.14.5):** nombres en el aire con `draw_text` a escala 1 a 4 en blanco, gris, ámbar, verde y rojo, siempre a la vista; las tres líneas de texto de cada placa de récord; y el nombre de cada placa también escrito en el mapa.

**Histórico (primer corte de `maptext`, 19 dic 2026, sustituido el mismo día tras la revisión a ciegas de las capturas):** el nombre solo en el rótulo del panel con Alt (ilegible: unos 6 píxeles a zoom 1); todo estado solo al pasar el ratón; y de lejos solo iconos sueltos (un punto naranja en el mando del horno, el icono gris de Rocket fuel, el objeto sobre cada placa), un rectángulo gris para el carbonero y cinco puntos verdes en el suelo para el tablero. El juez a ciegas los leyó como capas de depuración y echó en falta los nombres grandes, las cifras de la Compañía, los tanques, la puerta y la calzada rotas y el reloj.

## Fallos conocidos

- Vertex convierte el tablón de la escombrera en rocas.
- En el contenedor de los hilos no hay credenciales de Google: el repintado con Vertex se hace en el Mac.

## Estilo de los bocetos de diseño

Para los bocetos jugables en claude.ai: fuentes Archivo y Archivo Narrow; panel de juego oscuro `#16191c` con borde rojo minio `#d9472b`; agua `#2f7fb0`; ruinas en gris con trazo discontinuo y lo vivo en color.

## Vertex AI

Configuración de la tubería de imágenes (estaba en el README del repo hasta el 17 dic 2026).

- **Proyecto:** el tuyo de Google Cloud, con la API `aiplatform.googleapis.com` activada. El script no
  trae ninguno por defecto: lo lee de `VERTEX_PROJECT` (y la región de `VERTEX_LOCATION`), o de
  `vertex.local.env` en la raíz del repo, que está en `.gitignore`:
  ```bash
  VERTEX_PROJECT=<tu-proyecto>
  # VERTEX_LOCATION=global
  ```
- **Credenciales:** las de aplicación de `gcloud` (`gcloud auth application-default login`); si no
  hay, prueba con las de usuario. La cuota se carga al mismo proyecto (cabecera `x-goog-user-project`).

### Modelos que responden (probados el 15-12-2026)

| Modelo | Región | Endpoint |
|---|---|---|
| `gemini-3-pro-image` | `global` | `https://aiplatform.googleapis.com/v1/projects/<proyecto>/locations/global/publishers/google/models/gemini-3-pro-image:generateContent` |
| `gemini-3.1-flash-image` | `global` | igual, con `gemini-3.1-flash-image` |
| `gemini-2.5-flash-image` | `global` | igual, con `gemini-2.5-flash-image` |

Los tres devuelven PNG de 1024 × 1024 con texto solo y también editan a partir de una imagen de
entrada (probado con `gemini-3-pro-image`).
El catálogo de `us-central1` lista además `gemini-3.1-flash-image-preview` y `gemini-3.1-flash-lite-image`.

**Imagen no estaba disponible** en el proyecto de las pruebas: `imagen-4.0-generate-001`, `imagen-4.0-fast-generate-001`,
`imagen-4.0-ultra-generate-001` e `imagen-3.0-generate-002` responden «Publisher model … was not found
or your project does not have access to it» en `us-central1`, y no aparecen en el catálogo de modelos.

Recomendación: `gemini-3-pro-image` para piezas finales (mejor detalle y obedece mejor a las
referencias), `gemini-3.1-flash-image` para iterar rápido.

Las pruebas (texturas de ladrillo desde texto, prompt «seamless tileable texture of weathered red
industrial brick wall, top-down flat lighting, no perspective») estaban en `vertex-test/`; se quitaron
del repo el 20 dic 2026 al abrirlo: eran imágenes hechas desde cero que no usaba nada.

### `vertex-gen.sh`

```bash
./vertex-gen.sh <modelo> "<prompt>" <salida.png> [entrada.png ...]
```

- Con modelos Gemini, las imágenes de entrada sirven para editar o como referencias de estilo (varias).
- Variables: `ASPECT` (`1:1` por defecto), `SIZE` (`1K`, `2K`, `4K`; Gemini 3), `VERTEX_PROJECT` (obligatoria), `VERTEX_LOCATION`.
- Si se pide un modelo `imagen-*`, usa `:predict` en `us-central1` (hoy no responde, ver arriba).

Ejemplos:

```bash
./vertex-gen.sh gemini-3-pro-image "isometric factory boiler, top-down 3/4 view like a factory game" salida.png
./vertex-gen.sh gemini-3-pro-image "same machine but rusted and soot-stained" salida2.png salida.png
SIZE=2K ./vertex-gen.sh gemini-3-pro-image "..." grande.png referencias/boiler/boiler-N-idle.png
```

Gemini no da fondo transparente: para sprites hay que pedir fondo liso (p. ej. magenta `#FF00FF`) y
quitarlo después.

### Referencias de Factorio

Copiadas de
`~/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/data/base/graphics/entity/`
a `referencias/` (Factorio 2.0 ya no tiene carpetas `hr-`: estos archivos son la alta resolución).
Solo como referencia de estilo, ángulo y escala; **no se distribuyen con el mod**.

- `stone-furnace/`, `assembling-machine-1/`, `boiler/`, `steam-engine/`, `storage-tank/`,
  `offshore-pump/`, `burner-mining-drill/`, `wooden-chest/`, `iron-chest/`: todos los PNG de la
  entidad salvo los restos (`remnants`), con sombras, luces, fuego y reflejos.
- `pipe/`: `pipe-straight-horizontal.png` y `pipe-straight-horizontal-window.png`.
- `pipe-covers/`: las tapas de las cuatro direcciones y sus sombras.
