# El mapa del Valle

Cómo se hace el terreno del Valle, qué se decidió y por qué. Es el área «mapa» del diseño, con las
decisiones de Jorge del 15 y 16 de diciembre de 2026.

## Decisiones

| Fecha | Decisión |
|---|---|
| 15 dic | El río deja de ser la barrera. El Valle es **mar e islas**, con la costa y los acantilados que hace el propio juego. |
| 16 dic | **Al estilo de Story Missions**: el terreno es Nauvis tal cual y el plano se adapta a él, no al revés. |
| 16 dic | Mapa **8960000** con agua de tamaño 2 y frecuencia 0,5: Ermita Head en la tierra grande del oeste y Cwm Doran en la isla alargada del este. |
| 16 dic | El **mar es la barrera** del acto I: no hay relleno de agua hasta que despierta el plano inclinado. |
| 16 dic | **Plano del Valle** al empezar. Cada sitio aparece en el mapa del juego (M) cuando la radio lo nombra. |
| 16 dic | El mapa se **guarda dentro del escenario**, como en Story Missions (pendiente, ver abajo). |

Antes de esto se probaron dos caminos que ya no se usan: un río dibujado a mano (PR 22) y una
elevación propia con anclas y un estrecho forzado (PR 23). Las anclas bajo las ruinas dejaban
discos de tierra redondos y una cuña recta en el estrecho, y la Cápsula quedaba a 350 casillas del mar.

## Cómo lo hace Story Missions (la referencia)

- Cada misión es un **mapa guardado desde el editor** (`blueprint.zip`, de 19 a 75 MB sin comprimir).
  El script no genera terreno.
- El contenido (bases, vías, menas) se colocó a mano **donde el terreno lo permite**.
- **El terreno cierra zonas**: el relleno de agua y los explosivos de acantilado están apagados. El
  script abre pasos con `set_tiles` al cumplir un objetivo.
- El jugador se orienta con un **mapa ilustrado** al empezar cada misión, y el script cartografía
  solo unas decenas de casillas alrededor de cada objetivo cuando se activa.

## Cómo está hecho aquí

**Terreno** (`mod/the-old-company/terrain.lua`). Lo genera el juego con su elevación, su agua y sus
acantilados. Solo fijamos la semilla (`T.SEED`), el agua (`T.WATER`) y el punto de inicio de Nauvis
(`T.START`), que no se puede mover sin cambiar el mapa.

**Plano** (`layout.lua` y `layout-act2.lua`). Las coordenadas se movieron sobre este mapa con
`tools/factorio/nauvis_seeds.py`, que comprueba que lo construido queda en tierra y que la vía vieja
cruza un único brazo de mar entre los dos actos:

| Sitio | Coordenadas |
|---|---|
| Cápsula | (-910, -310) |
| Grindle Row | (690, 8) |
| Pozo Maestro | (860, 390) |
| Nudo de Hollow Cross (origen) | (1070, 500) |
| Cruce del estrecho | de (338, -38) a (468, -62), unas 130 casillas |

**Barrera** (`scripts/lib.lua`, `lock_landfill`). La tecnología de relleno de agua está apagada (y a
la vista) hasta que despierta el plano inclinado (`scripts/incline.lua`), que además reconstruye la
calzada. Antes de eso, al estrecho solo se cruza a pie por el bajío de la calzada rota. El agua
profunda (`toc-ermita-deep-water`) tampoco admite pilares de vía elevada.

**Plano del Valle** (`scripts/valley_map.lua`). Se abre una vez al llegar, y después desde el botón
«Mapa» de la radio o con `/toc-map`. La imagen está en `graphics/gui/valley-map-{en,es}.png`
(una por idioma, porque lleva los nombres escritos) y la dibuja `art/map/valley_map.py` a partir de
la vista del mapa (`art/screens/nauvis/valley-8960000.png`) y de los nombres de los archivos de
idioma. Si cambia el mapa, el plano o un nombre, hay que volver a ejecutar ese script.

**Revelar sitios** (`scripts/radio-messages.lua`, campo `reveal`). Cuando llega un mensaje, se
cartografía el sitio que nombra:

| Mensaje | Sitio |
|---|---|
| m2 | lavadero |
| m7 | apeadero de Ermita |
| m13, m14 | plano inclinado y estrecho |
| m15 | estrecho y Grindle Row |
| xL / xP | caleras / casa de bombas |
| m8, m16 | Cwm Doran (y Grindle Row) |
| m24, m25 | pozo Maestro |

Al empezar solo se ve el entorno de la Cápsula (±256 casillas). En las partidas viejas, al actualizar
el mod se revela lo que la radio ya había nombrado.

## Pendiente

- **Guardar el mapa en el escenario.** Hay que generar la zona de los actos I y II una vez y
  guardarla como mapa del escenario. Necesita Factorio con ventana (el editor). Así el mapa no
  depende de cómo genere cada versión del juego y se puede retocar a mano. Pesará decenas de MB.
- Retoques a mano en el editor, cuando el mapa esté guardado.
- Los bordes de los actos III y IV (Samar, Emsbach y la costa de Saint Orrin).
- Comprobar si la vía elevada puede pasar sobre los acantilados.

## Herramientas

- `python3 -m tools.factorio.nauvis_seeds`: prueba semillas de Nauvis y coloca los actos encima.
- `python3 art/map/valley_map.py`: dibuja el plano del Valle.
- `python3 -m tools.factorio.e2e_act1`, `e2e_act2`, `e2e_signals`: pruebas de punta a punta (en el Mac,
  sin ventana).
