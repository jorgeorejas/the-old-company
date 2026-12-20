# Tráiler de 60 s: guion gráfico

**Apuesta (17 dic 2026, Claude):** guion para un tráiler de 60 segundos hecho solo con planos que ya sacan nuestras herramientas (`tools/factorio`, ver [herramientas.md](../docs/herramientas.md)). Sin confirmar por Jorge.

## Qué se puede sacar y qué no

- **Sin ventana** (`python3 -m tools.factorio screens ...`): fotos fijas de 1920 × 1200 dibujadas con los sprites del juego. No dibuja transiciones de casillas, humo, luces ni interfaz. El 17 dic, `incline-before.png` e `incline-after.png` salieron idénticas byte a byte en `.factorio-test/screens/`: el dibujo sin ventana no sirve para el antes/después de una ruina; para eso, cliente.
- **Con cliente** (`--client`, y siempre la radio y cualquier ventana): un Factorio de verdad, sin sonido, que solo arranca si Jorge no está jugando. Es lo que hizo las capturas de `art/screens/act1-ruins/`, `radio-left/`, `guia-inicio/` y `jugable/`.
- **Movimiento:** las herramientas solo sacan fotos fijas. El movimiento sale de montar: paneos y zooms lentos sobre cada foto, o varias fotos seguidas del mismo sitio con `python3 -m tools.factorio tick N` entre una y otra (servidor con `--keep`). Un vídeo de juego de verdad pide grabar la pantalla con el juego abierto, fuera de estas herramientas.
- **Pendiente:** no hay orden probada para sacar el cuadro que sale al pasar el ratón por una máquina de la ruina, que es la mecánica central. Sin él, el tráiler lo cuenta con texto.
- **Pendiente:** música. Ninguna pista elegida ni con licencia; el diseño de la radio pide estática al abrir y un pitido corto al llegar un mensaje ([radio.md](../docs/radio.md)).

## Planos

Coordenadas de `mod/the-old-company/layout.lua`. Los textos en pantalla son frases de la radio tal cual están en `locale/` (inglés y `es-ES`) o rótulos nuevos, marcados como tales.

| # | Tiempo | Plano | Cómo se saca | Ya existe | Texto en pantalla (EN / ES) |
| --- | --- | --- | --- | --- | --- |
| 1 | 0:00–0:05 | El Valle en vista de mapa, zoom lento hacia la cápsula | `screens --map --at valle=0,-600@0.05` | [valle-mapa.png](../art/screens/headless-test/valle-mapa.png) (960 px) | «...relay seven, recording.» / «...relé siete, grabando.» (m1) |
| 2 | 0:05–0:10 | La cápsula sola en la hierba | `screens capsule-before` | [capsule-before.png](../art/screens/factorio-screens/capsule-before.png) | «Welcome to the Valley.» / «Te doy la bienvenida al Valle.» (m1) |
| 3 | 0:10–0:16 | La ventana de la radio con el historial | `screens --client radio` | [radio.png](../art/screens/radio-left/radio.png) | «Don't trust the maps on the walls; the Company drew them for shareholders.» / «No te fíes de los mapas de las paredes; la Compañía los dibujó para los accionistas.» (m1) |
| 4 | 0:16–0:22 | El lavadero dormido: el hueco junto a la bocamina | `screens --client washery-before` y primer plano a zoom 1,5 | [washery-before.png](../art/screens/act1-ruins/washery-before.png), [washery-pithead-close.png](../art/screens/act1-ruins/washery-pithead-close.png) | Rótulo nuevo: «Every ruin is missing something.» / «A cada ruina le falta algo.» |
| 5 | 0:22–0:28 | El lavadero despierto (corte seco desde el 4, mismo encuadre) | `screens --client washery-after` | [washery-after.png](../art/screens/act1-ruins/washery-after.png) | «Hear that? That's the washery. Thirty years quiet.» / «¿Lo oyes? Es el lavadero. Treinta años callado.» (m4) |
| 6 | 0:28–0:34 | Casa de bombas: pozo inundado y caldera, de cerca | `--client`, zoom 3 sobre el pozo y la caldera | [pumphouse-shaft-close.png](../art/screens/act1-ruins/pumphouse-shaft-close.png), [pumphouse-boiler-close.png](../art/screens/act1-ruins/pumphouse-boiler-close.png) | Sin texto |
| 7 | 0:34–0:39 | Las caleras despiertas, paneo a lo largo de la cinta | `screens pumphouse-after --keep` (despierta las ruinas) y luego `screens --at caleras=-483,-529@1.75` | [limekilns-awake.jpg](source/limekilns-awake.jpg) | «Lime for the mortar, lime for the fields.» / «Cal para el mortero, cal para los campos.» (xL) |
| 8 | 0:39–0:45 | El plano inclinado y el estrecho | `screens incline-after` y [estrecho.png](../art/screens/valle-nauvis/estrecho.png) | Sí | «My mother called it the only honest machine in the Valley.» / «Mi madre decía que era la única máquina honrada del Valle.» (m13, recortada) |
| 9 | 0:45–0:51 | Los pueblos: el tablón de obras del puente de Emsbach | `--client`, como en el PR 36 | [works-board.png](../art/screens/jugable/works-board.png) | «The Valley was never a place, it was a timetable.» / «El Valle nunca fue un lugar, fue un horario.» (m7) |
| 10 | 0:51–1:00 | Cartel final | `python3 marketing/make_visuals.py` | [key-art.jpg](key-art.jpg) | «The Old Company» · «Four acts and an epilogue · Peaceful · Space Age optional» / «Cuatro actos y un epílogo · Sin enemigos · Space Age opcional» |

## Notas de montaje

- Las capturas de cliente de `art/screens/` están a 960 px: valen para un tráiler a 960 o para una ventana pequeña; para 1080p hay que volver a sacarlas (el original de 1920 × 1200 queda en `.factorio-test/screens/`, que no se sube).
- Los planos 4 y 5 son la idea del tráiler: mismo encuadre, ruina gris y ruina viva. Conviene sacarlos en la misma tanda.
- Ningún plano enseña el acto II por dentro salvo el tablón (Grindle Row, Low Kessick y el pozo Maestro no tienen capturas todavía): **pendiente** sacarlas con `--client` si se quiere un plano de pueblo.
