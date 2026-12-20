# Prueba de mods externos en la partida (16 dic 2026)

Jorge pidió ver la partida con y sin dos mods de la comparativa ([mods.md](mods.md)): **Abandoned Ruins** y **Cargo Ships**. Esta página guarda lo que salió. Ninguno entra en el paquete de mods: Abandoned Ruins sigue descartado y Cargo Ships queda como idea para el puerto de Saint Orrin (acto III).

## Cómo se probó

- Escenario `the-old-company`, mod 0.8.1 (commit `1ff703d`), Factorio 2.1.25, semilla 8960000.
- Copia aparte del repo y carpetas de datos y mods propias de la prueba: ni la instalación de Jorge ni su carpeta de mods se tocaron, y el código del mod y su `info.json` no cambiaron.
- Mods bajados del portal (versión 2.1 de cada uno, sha1 comprobado):
  - Abandoned Ruins: `AbandonedRuins_updated_fork` 1.6.0 (el núcleo, solo no hace nada) y `AbandonedRuins-base` 0.2.1 (el juego de ruinas).
  - Cargo Ships: `cargo-ships` 2.1.9, con `cargo-ships-graphics` 2.1.0, `Robot256Lib` 2.1.4, `cargo-ships-floating-electric-pole` 2.1.0 y `cargo-ships-oil-rig` 2.1.4.
- Capturas sin ventana (dibujadas con los sprites del juego), salvo las del puerto, que se sacaron con un cliente de verdad, sin sonido, porque el dibujo sin ventana no sabe pintar las vías de agua.

## Sin mods (base)

| Vista | Captura |
| --- | --- |
| Cápsula y primeras ruinas | ![base-capsule](../art/screens/mods-trial/base-capsule.png) |
| El estrecho y el bajío de la vía vieja | ![base-strait](../art/screens/mods-trial/base-strait.png) |
| Ermita Head, vista de mapa | ![base-map](../art/screens/mods-trial/base-map.png) |
| Este de la isla y el mar, vista de mapa | ![base-map-east](../art/screens/mods-trial/base-map-east.png) |

## Con Abandoned Ruins

Las mismas vistas de la cápsula y del estrecho salen iguales que sin el mod ([ruins-capsule](../art/screens/mods-trial/ruins-capsule.png), [ruins-strait](../art/screens/mods-trial/ruins-strait.png)): ahí no aparece ninguna ruina. Las ruinas al azar salen en otros sitios:

| Dónde | Qué hay | Captura |
| --- | --- | --- |
| (−1073, −394), a ~150 casillas del inicio de la vía vieja y a ~200 del cobre | Muro de piedra, 3 depósitos y tuberías | ![ruins-near-oldrail](../art/screens/mods-trial/ruins-near-oldrail.png) |
| (−879, −622), a ~300 casillas al norte de la cápsula | Restos de una centrifugadora y un cofre de madera | ![ruins-centrifuge](../art/screens/mods-trial/ruins-centrifuge.png) |
| (−1460, 361) | 5 hornos eléctricos, cintas turbo y insertadores bulk | ![ruins-turbo-furnaces](../art/screens/mods-trial/ruins-turbo-furnaces.png) |
| (−1102, −1196) | 2 torretas de un bando enemigo con munición (las cajas amarillas: el dibujo sin ventana no pinta torretas) | ![ruins-turrets](../art/screens/mods-trial/ruins-turrets.png) |
| (910, 1173), en Cwm Doran | Fábrica pequeña: máquinas de ensamblaje 2, hornos de acero, insertadores rápidos | ![ruins-farm-910](../art/screens/mods-trial/ruins-farm-910.png) |

Lo que se vio:

- **Al empezar la partida no sale casi ninguna.** El escenario genera de golpe todo el mapa que se ve al principio y el mod tiene un fallo: su cola de ruinas tiene un solo hueco (`queue.ruins[#queue.ruins] = item` escribe siempre en el 0), así que de todos los chunks generados en un mismo tick sobrevive una ruina como mucho, y esa cayó en agua. Las ruinas aparecen solo en los chunks que se generan después, al explorar. Para las capturas se generó el resto del mapa poco a poco, como haría un jugador: salieron 17 ruinas en 1.200 chunks.
- **No pisó nuestras ruinas, la vía vieja ni las menas** en esta prueba: nuestras ruinas están en chunks que ya existen al empezar, y el mod solo construye en chunks nuevos. Pero para hacer sitio borra todo lo que no sea mena en un cuadrado de hasta 32 casillas, y ese cuadrado puede tocar un chunk vecino ya generado: no está garantizado.
- **Botín fuera de época:** cintas turbo, hornos eléctricos, insertadores bulk, centrifugadora, bombas de petróleo, máquinas de ensamblaje 2. Todo se puede desmontar y recoger en el acto I: se salta las llaves del árbol.
- **Torretas y minas de un bando enemigo propio** (`AbandonedRuins:enemy`, sin alto el fuego) en una partida pacífica.
- El escenario carga sin errores y `e2e_act1` pasa 9 de 9 con el mod puesto.

Confirma el descarte: son ruinas al azar con botín; las nuestras son acertijos fijos.

## Con Cargo Ships

Puerto de prueba puesto por script junto a la costa de Ermita Head, al norte del estrecho: 73 tramos de vía de agua, un puerto, dos boyas, un barco de carga con su motor, una barca suelta y un poste flotante.

| Vista | Captura |
| --- | --- |
| El barco en la vía de agua (cliente) | ![ships-port-client](../art/screens/mods-trial/ships-port-client.png) |
| El puerto y la barca suelta en el mar (cliente) | ![ships-port-wide-client](../art/screens/mods-trial/ships-port-wide-client.png) |

Lo que se vio:

- **Las vías de agua no se pueden poner en nuestro mar.** El mod marca todas las vías con la capa `toc_slope` (`data-final-fixes.lua`) y las vías de agua de Cargo Ships son del mismo tipo que las de tren, así que también la llevan; el agua profunda del mar entre actos (`toc-ermita-deep-water`) tiene esa capa. Para la foto, el script cambió un trozo de mar a `deepwater` normal. Las vías de agua solo caben en el agua normal (lagos y la franja de 2 casillas junto a la costa).
- **La barca suelta sí cruza el mar.** `indep-boat` es un vehículo (tipo `car`) y se puede poner y conducir sobre el agua profunda del acto I: rompería la barrera. Llega con la tecnología `water_transport` (pide `logistics-2` y `engine`), que hoy no bloquea nada nuestro. El puerto, las boyas, la plataforma petrolífera y el poste flotante también se pueden poner en ese mar.
- Si un día lo usamos para Saint Orrin: el puerto necesitaría su propio agua (sin `toc_slope`) y habría que bloquear `water_transport` hasta el acto III o quitar la barca suelta.
- **Desde v0.14.7 (apuesta, 19 dic 2026, Claude):** si `cargo-ships` está instalado, `water_transport` queda apagada (sale bloqueada en el árbol) hasta que se abre el acto III, con la dependencia opcional `? cargo-ships` en `info.json`.
- **Desde v0.15.3 (apuesta, 20 dic 2026, Claude), solo en nuestro escenario:** `lib.sea_tech` la apaga al empezar nuestro escenario (o uno de pruebas) y al cargar una partida suya, y la enciende al abrirse el acto (`act3.open`). ~~De v0.14.7 a v0.15.2 se apagaba en `data-final-fixes.lua`~~ (**Histórico:** eso valía para todas las partidas, y Cargo Ships quedaba roto en el modo libre). En cualquier otra partida queda como la define Cargo Ships; una de otro modo que jugó esas versiones la recupera una vez al actualizar (`control.lua`, solo si Cargo Ships la tiene encendida y nadie la ha investigado). `test/data_test.lua` comprueba que los datos no la tocan, con y sin el mod; `test/gate_freeplay_test.lua`, el arreglo único; `python3 -m tools.factorio.e2e_cargo_ships` (12/12), con un Cargo Ships de mentira (`tools/factorio/test-mod/cargo-ships-stub`, solo la tecnología): en el modo libre se puede investigar, en nuestro escenario está bloqueada hasta el acto III, y las partidas de 0.15.2 la recuperan (modo libre) o la siguen teniendo bloqueada (nuestro escenario). Los dibujos de sus barcos no se usan: ver [arte.md](arte.md#barcos-quinta-pasada-v0147-19-dic-2026-claude).
- El escenario carga sin errores y `e2e_act1` pasa 9 de 9 con los cinco mods puestos.

## Cosas que quedan

- La prueba usó la 0.8.1; después entró la 0.9.0 (sin rellenar con tierra hasta el plano inclinado). No cambia nada de lo de arriba.
- Las carpetas de la prueba se borraron al acabar; los mods bajados no se guardan en el repo.
