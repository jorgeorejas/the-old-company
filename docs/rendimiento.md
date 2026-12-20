# Rendimiento

Qué cuesta The Old Company encima de la base de un jugador. Jorge preguntó «a nivel rendimiento qué tal funcionará?» (19 dic 2026). `e2e_soak` ya medía el mundo del mod solo (2.000 UPS o más con todo despierto); faltaba medirlo con una base grande al lado, que es donde un mod se nota. Medido el 19 dic 2026 (v0.14.5; la última vuelta, ya de madrugada del 20) con `tools/factorio/e2e_perf.py`, sin otra partida corriendo, en el ordenador de pruebas (Apple, arm64, 10 núcleos, Factorio 2.1.25).

## Resumen

- **Los scripts del mod cuestan 0,02–0,03 ms por tick** de media sobre una base de unos 5,3–6 ms por tick (170–190 UPS): menos del 0,5 % del tick. Con todo despierto (actos I–IV, la plataforma y Upcast) son 0,03 ms.
- **El tick entero, con el mod y todo despierto, es el del juego base** dentro del ruido de la máquina: +2 % y +3 % en la última vuelta (−0,3 % y +5 % en la anterior); de una vuelta a otra, el mismo guardado varía hasta un 20 %. El mundo del mod solo (sin base) son 0,16 ms por tick.
- **Había un tirón de 120 ms una vez por minuto** (los avisos, `scripts/reminders.lua`, buscaban en toda la superficie cinco veces en el mismo tick) y **otro de 9 ms cada segundo** mientras la guía de inicio espera el primer motor de vapor. Arreglados en v0.14.5: el peor tick de scripts pasa de 123 ms a 8,6 ms en la base grande (y de 57 a 9,8 ms en el mundo del mod solo).
- **Un fallo sin Space Age** (no de rendimiento): sin el DLC no hay vías elevadas y Hollow Cross no podía poner su viaducto (`could not place rail-ramp`). **Arreglado en v0.14.9:** sin vías elevadas, Hollow Cross se construye a nivel ([ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149)).

## La base de prueba

Un mod solo de pruebas, `tools/factorio/test-mod/the-old-company-perf/`, la construye por script (`remote.call("toc_perf", "build", superficie, opciones)`), igual en todas las configuraciones, en la franja vacía al oeste del Valle (x de −2.880 a −2.040, y de −1.300 a 1.340: el mapa del Valle mide 5.760 de ancho y el borde oeste está en x = −2.000, así que no pisa nada del mod). En el juego base, en el mismo sitio de Nauvis, sin enemigos y en modo pacífico, como el Valle. Todo sobre hormigón y con cofres infinitos a cada lado, para que nada se duerma:

| Parte | Tamaño |
| --- | --- |
| Producción | 960 filas de 25 máquinas: 12.000 máquinas de ensamblaje 1 (engranajes y cable de cobre) y 12.000 hornos eléctricos (hierro y acero), 48.104 insertadores rápidos, 151.680 cintas exprés, 1.920 cargadores |
| Trenes | 50 líneas rectas de 160 casillas, cada una con una parada en cada punta y un tren de dos locomotoras y dos vagones que va y viene (esperas distintas, para que no arranquen todos a la vez) |
| Robots | 6 roboports y 500 robots logísticos llevando placas 200 casillas, siempre todos ocupados |
| Laboratorios | 80, con rojos y verdes, en una investigación larga que vuelve a empezar al acabar |
| Vapor | 10 bombas costeras, 10 calderas y 20 motores de vapor |
| Corriente | interfaces de energía en los postes (25.181 postes medianos) |

En el juego base corre a 170–190 UPS en esta máquina (5,3–5,8 ms por tick): una base grande de verdad, dentro de lo que pedía la prueba (60–200 UPS). En un PC de jugador corriente, más lento por núcleo, iría más cerca de 60–100.

## Cifras

`factorio --benchmark` sobre el mismo mapa, 3.600 ticks por configuración tras un minuto de rodaje, `--benchmark-verbose wholeUpdate,scriptUpdate`. «Scripts» es `scriptUpdate`: el tiempo de los manejadores de todos los mods en ese tick (en el juego base, el del modo libre y el constructor, casi cero).

| Configuración | ms/tick | p99 | UPS | Scripts ms/tick | Scripts p99 | Peor tick de scripts |
| --- | --- | --- | --- | --- | --- | --- |
| Juego base (`vanilla`) | 5,297 | 6,156 | 189 | 0,0003 | 0,0005 | 0,002 |
| Juego base con Space Age | 5,285 | 6,097 | 189 | 0,0003 | 0,0005 | 0,002 |
| The Old Company, inicio del acto I | 5,303 | 6,105 | 189 | 0,0169 | 0,446 | 6,67 |
| The Old Company, todo despierto | 5,409 | 6,638 | 185 | 0,0243 | 0,855 | 7,26 |
| The Old Company con Space Age, inicio del acto I | 5,319 | 6,180 | 188 | 0,0175 | 0,459 | 6,90 |
| The Old Company con Space Age, todo despierto | 5,435 | 6,538 | 184 | 0,0274 | 0,969 | 8,65 |
| El mundo del mod solo, todo despierto, sin base | 0,162 | 0,840 | 6.158 | 0,0550 | 0,718 | 9,85 |

«Todo despierto» es lo de `e2e_soak`: `act-1-debug` con cada ruina de los actos I a IV despierta, los pueblos alimentados, la decisión («Give it to the villages») y, con Space Age, la vieja plataforma y Upcast.

La vuelta anterior, con el mismo código salvo la guía, dio 5,82 / 5,68 / 5,76 / 5,80 / 5,72 / 5,98 ms en ese orden (de 167 a 176 UPS) y los mismos scripts. Ruido: el mismo guardado, medido dos veces seguidas, dio 5,96 y 6,61 ms (juego base con Space Age) y 6,21 y 7,58 ms (inicio del acto I); el ordenador sube y baja de frecuencia. Por eso el umbral fino es el de los scripts, que el juego mide aparte, y el del tick entero solo caza un error grueso.

Antes del arreglo, en la misma base y con todo despierto con Space Age: 6,48 ms por tick, scripts 0,0555 ms de media y **122,7 ms el peor tick**. El mundo del mod solo: 0,31 ms por tick, scripts 0,19 ms de media, p99 9,4 ms (cada segundo) y 57 ms el peor.

## Qué cuesta más (perfilador)

El perfilador del juego (`helpers.create_profiler`) alrededor de cada `tick`, `upkeep` y manejador de eventos de cada módulo del mod, 10 min de juego con todo despierto y Space Age sobre la base grande. Tiempo inclusivo (un `tick` que llama a otro cuenta los dos).

| Manejador | ms/tick | Veces | ms por vez | Cuándo |
| --- | --- | --- | --- | --- |
| `act2/init.tick` (casi todo `act2/village.tick`) | 0,0151 | 600 | 0,91 | cada segundo: los cuatro pueblos de los actos II y III, los trenes en sus apeaderos |
| `reminders.tick` | 0,0077 | 60 | 4,62 | cada 10 s: una franja del mapa por vez (antes, 23 ms de media y 120–155 ms una vez por minuto) |
| `event.on_train_changed_state` | 0,0015 | 8.541 | 0,006 | cada cambio de estado de un tren (los 50 de la base cuentan) |
| `records.tick` | 0,0008 | 60 | 0,49 | cada 10 s: las placas |
| `signals/engine.on_tick` | 0,0006 | 3.600 | 0,006 | cada 10 ticks |
| el resto (40 manejadores) | menos de 0,001 cada uno | | | |

Lo único que crece con la base del jugador son las búsquedas en toda la superficie (las de los avisos y la de la guía) y, muy poco, los trenes (`on_train_changed_state` y la vigilancia de los apeaderos recorren todos los trenes del Valle: 0,1 ms por segundo con 50). Una búsqueda en todo el Valle cuesta unos 20 ms en la base grande, busque lo que busque: son 15.000 chunks y unos 550.000 objetos (200.000 de ellos árboles).

## Lo que se arregló (v0.14.5)

Apuestas (19 dic 2026, Claude); ver [decisiones.md](decisiones.md).

- **Avisos (`scripts/reminders.lua`):** cada minuto buscaban en toda la superficie perforadoras, calderas, generadores, laboratorios y, para ver si faltaba corriente, todas las máquinas e insertadores, y leían el estado de cada una: 155 ms en un tick (110 solo la corriente). Ahora: una sola búsqueda para las cuatro clases, hecha por franjas del mapa, una franja cada 10 s (seis por minuto); las comprobaciones se hacen al tener las seis, como antes una vez por minuto. Las máquinas cortas de corriente solo se buscan si algún generador del jugador está dando todo lo que puede (en una red corta de corriente, todos lo están), y sin los insertadores (dos de cada tres en una base grande; uno corto de corriente está junto a una máquina que también lo está). `e2e_perf` comprueba que siguen viendo una caldera y una perforadora de combustión sin combustible y máquinas cortas de corriente.
- **Guía de inicio (`scripts/guide.lua`):** el paso «power» buscaba cada segundo un motor de vapor del jugador que diera corriente en toda la superficie (9 ms sin base, unos 20 con una grande). Ahora mira cada 5 s (el paso se nota como mucho 5 s tarde), y guarda la respuesta en `storage` para que todos los jugadores de una partida multijugador vean lo mismo.

Lo que no se tocó por no ser barato: los pueblos (0,9 ms por segundo, independiente de la base) y la vigilancia de trenes de los apeaderos.

## La prueba (`e2e_perf`)

```sh
python3 -m tools.factorio.e2e_perf                  # todo, unos 15 min
python3 -m tools.factorio.e2e_perf --only vanilla,toc-awake --machines 6000 --ticks 1800
```

Umbrales, en cada configuración con el mod:

- **Scripts de media por debajo de 0,5 ms por tick.** Medido: 0,02–0,03 ms con la base (0,055 el mundo solo). 0,5 ms es quince veces eso y el 8 % de un tick de 6 ms: una búsqueda en toda la superficie cada segundo (20 ms / 60 = 0,33 ms) ya se acerca, y el ruido de la máquina no llega.
- **p99 de scripts por debajo de 2 ms.** Medido: 0,97 ms (los pueblos, cada segundo).
- **Ningún tick de scripts por encima de 20 ms.** Medido: 8,6 ms (9,8 el mundo solo). Es el que habría fallado antes del arreglo (123 ms).
- **El tick entero, todo despierto, a menos de un 50 % del tick del juego base.** Medido: +2,1 % y +2,8 %. Holgado por el ruido (hasta un 20 %): solo caza un error grueso; el coste del mundo del mod lo mide `e2e_soak` (2.000 UPS).

También comprueba que la base sigue entera tras el rodaje (la primera versión del constructor perdía media base en el Valle: un chunk generado después de construir se volvía vacío) y que trabaja (robots ocupados, investigación en curso, trenes en marcha), y escribe las cifras en `<datos>/perf/perf.json`. Corre en su propia carpeta, `<datos>/perf`.

## Pendiente

- ~~Hollow Cross sin Space Age~~ (hecho en v0.14.9, 20 dic): sin `rail-ramp`, Hollow Cross se construye con un trazado a nivel ([ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149)); `e2e_perf` ya no deja pasar «could not place» como fallo conocido, y `e2e_vanilla` lo comprueba. Medido tras el arreglo, `e2e_perf --only vanilla,toc-act1,toc-awake --machines 2000 --ticks 600`: 10/10, sin errores en el registro.
- Medir en un PC de jugador corriente: las cifras de aquí son de un procesador rápido por núcleo.

## Pruebas de esta medida

`e2e_perf` 27/27 (la tabla de arriba), y la batería entera con el arreglo: `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 12/12, `e2e_gui` 27/27, `e2e_harness` 22/22, `e2e_epilogue` 49/49, `e2e_migrate` 111/111, `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6 a solas (8.501 UPS el escenario real y 5.858 todo despierto; en la revisión de v0.14.5, antes del arreglo, 6.033 y 2.539).
