# Acto III: la costa de Saltmouth

**Apuesta (17 dic 2026, Claude, acto3.md):** todo lo de esta página. Jorge delegó el diseño de los actos el 17 dic 2026 («I trust your design decisions»), pero nada de aquí está confirmado ni jugado. Cada decisión lleva su marca para que el crítico y Jorge puedan tocarla una a una.

Qué cubre: la costa de Saltmouth (horas 15–25 del arco), con el puerto de Saint Orrin, Marrow Bank (Emsbach), la marisma de Ebbwater con el único crudo del Valle, Thornfell vacío como secundaria, la ruina de señales 4 y el cargadero de mineral con el mareógrafo como cierre. Mensajes de radio 27 a 35, el giro LIVE y la pregunta 3. Llaves: Fluid wagon (muelle de Saint Orrin) y Production science pack (cargadero), según `key-list.lua`.

Páginas que manda respetar: [ruinas.md](ruinas.md) (reglas comunes), [radio-guion.md](radio-guion.md) (textos 27–35 aprobados), [pueblos.md](pueblos.md), [arbol.md](arbol.md), [records.md](records.md), [mapa.md](mapa.md).

## Resumen en diez líneas

1. **Apuesta (17 dic 2026, Claude, acto3.md):** Saltmouth es la península al este de Emsbach, al otro lado de un estuario de ~45 casillas. Se entra por el viaducto del estuario, que restaura el pozo Maestro (m26, «The coast is open»).
2. **Apuesta (17 dic 2026, Claude, acto3.md):** cuatro ruinas en el arco, cada una con una idea nueva: los pozos de Ebbwater (proporción de crudo y la primera investigación con candado a la vista), Halfway Loop (señales en vía única), el muelle de Saint Orrin (una refinería se para si una salida está llena) y el cargadero (cargar con la marea, no con el reloj: circuitos y reserva).
3. **Apuesta (17 dic 2026, Claude, acto3.md):** el crudo solo está en la marisma de Ebbwater; el petróleo llega por el disparador normal (minar crudo), la ciencia azul por el laboratorio, sin candados nuevos.
4. **Apuesta (17 dic 2026, Claude, acto3.md):** la llave Fluid wagon vuelve con el muelle de Saint Orrin; la llave Production science pack, con el cargadero.
5. **Apuesta (17 dic 2026, Claude, acto3.md):** pueblos con manía propia: Saint Orrin pide el triple cuando entra la flota (demanda variable, ensayo del cargadero), Ebbwater no quema carbón de la Compañía (pide combustible sólido), Marrow Bank paga la Confianza por cuentas cada 20 min con un 10 % más.
6. **Apuesta (17 dic 2026, Claude, acto3.md):** Thornfell, el pueblo vacío, está en el islote frente a Saint Orrin; la secundaria empieza con una obra del tablón (calzada, 1.000 de Confianza; 6.000 desde v0.11.3) y solo crece si su reserva no se vacía nunca durante 30 min.
7. **Apuesta (17 dic 2026, Claude, acto3.md):** de las ruinas de señales 3 y 4, solo Halfway Loop va en este acto: es la vía única de la costa, y al despertar se convierte en la línea del jugador. Es la primera ruina del acto, porque es la entrada en tren a Saltmouth. **Cambio de integración (17 dic 2026, Claude):** Longwall Crossing no va a Emsbach (Tallyman's Crossing ya ocupa el centro de la isla, ver [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach)); pasa a la reserva de los «cruces sin señalizar», la secundaria del acto II.
8. **Apuesta (17 dic 2026, Claude, acto3.md):** el giro LIVE salta con el primer tren del jugador que para en Saint Orrin; la cabecera de la radio pasa de «recording» a «LIVE» y no vuelve atrás.
9. **Apuesta (17 dic 2026, Claude, acto3.md):** cada paso del acto tiene una meta a la vista en la guía (capítulo del acto III, con flecha y marca) y dice qué investigación falta cuando algo depende de ella. Las pistas de la radio siguen a los 20 y 40 min, y a los 8 min la guía señala el hueco.
10. **Apuesta (17 dic 2026, Claude, acto3.md):** Cargo Ships queda fuera. Los barcos del acto (petrolero y carboneros) son fantasmas de la Compañía movidos por script, como los trenes fantasma.

## Lecciones de la prueba de juego que aplica esta página

Las dos pruebas a ciegas (veterano y novato, 17 dic) se perdieron hacia el minuto 15: ruinas sin hueco visible, piezas detrás de investigaciones que no aparecían en el árbol, ninguna meta tras la guía y pistas que llegaban cuando ya habían abandonado. **Apuesta (17 dic 2026, Claude, acto3.md):** reglas para todo el acto III.

| Regla | Cómo se cumple aquí |
| --- | --- |
| Toda ruina se lee al pasar el ratón | Cada pieza dice qué entra, qué sale, a qué ritmo y su estado («Salida llena: petróleo ligero»). El hueco es una marca en el suelo con lo que entra y lo que sale, sin nombrar la pieza |
| El hueco dice que falta algo | Placa de hueco común `toc-gap-<an>x<al>` (p. ej. `toc-gap-3x3`), con su texto: «Falta una máquina: entra X, sale Y». **No existe todavía:** hoy los huecos del lavadero y de la casa de bombas son solo un rectángulo dibujado (`lib.draw`) que no se puede señalar. La define [epilogo-impl.md](epilogo-impl.md#datos-nuevos-data-stage) y la usan los actos III, IV y el epílogo; conviene ponerla también en los dos huecos del acto I |
| Si depende de investigar, lo dice | El texto del hueco y el del tablón del pueblo llevan `[technology=…]` con lo que falta: Oil gathering (pozos), Advanced oil processing (muelle), Oil processing (Ebbwater pide combustible sólido) |
| Siempre hay una meta a la vista | Capítulo del acto III en la ventana de la guía: lista de metas del acto, la actual con flecha y marca, las hechas tachadas, las bloqueadas con su motivo. Los capítulos van con su propio ajuste, «Act goals» (`toc-goals`, por jugador, activo por defecto), aparte del de la guía de inicio: quien apaga el tutorial del acto I sigue viendo adónde ir |
| La pista no llega tarde | A los 8 min de atasco la guía añade «Mira la marca del hueco» y apunta la flecha al hueco; la radio sigue con sus pistas a los 20 y 40 min (decididas en [ruinas.md](ruinas.md)) |
| La pista no llega antes de tiempo | **Apuesta (17 dic 2026, Claude, integración):** el reloj de atasco de una ruina solo corre mientras el jugador puede resolverla: con la investigación que pide el hueco ya hecha y la ruina encontrada (o, si no la ha encontrado, desde que despiertan las anteriores, como en el acto I). Investigar no es estar atascado. Misma idea que el acto IV, que empieza el reloj cuando el horno se ahoga |
| La radio da sentido, la guía da la meta | Morwen nunca explica mecánicas; la guía nunca habla en primera persona ([radio.md](radio.md)) |
| Nada esencial solo por radio | Lo que revela un mensaje (cartografiar un sitio) también lo hace la guía al llegar a esa meta |

## Geografía

Medida en el juego el 17 dic 2026 con `calculate_tile_properties` (elevación) sobre la superficie `toc-valley`, semilla 8960000, cada 12 casillas. Las coordenadas son absolutas, en el mismo marco que `layout.lua` y `layout-act2.lua`.

```
 y        x: 1560      1700        1900        2100   2200   2300
  650                  marsh lobe                 . bar .
  700                  [wells]                    . bar .      (Works: NE, act IV)
  800                  [still][Ebbwater]          [staithe pier]
  850  Marrow  ~estuary~ ====== Halfway Loop ======= [bunkers]
  900  Bank(Emsbach)    ........ Saltmouth hill ..........
 1000                          (high ground)       Saint Orrin [quay] ~sea~
 1130                                         causeway ~~~~ Thornfell (islet)
 1300                   south end of the headland
```

- **Saltmouth (la península):** tierra de x 1700 a 2160, y 760 a 1400. Llana y baja al norte (elevación 0–15), loma alta en el centro (x 1720–2140, y 890–1240).
- **Estuario de Emsbach:** agua entre la costa este de Emsbach (x ≤ 1645) y Saltmouth (x ≥ 1695) a la altura y = 856; ~45 casillas.
- **Marisma de Ebbwater:** el lóbulo bajo del noroeste (x 1708–1812, y 648–800), entre agua y tierra a elevación −2…3. El script pone ahí suelo de marisma (`water-mud` y `water-shallow`, que en 2.x se pisan y admiten edificios; ver riesgos).
- **La barra:** un bajío de x 2076–2124 que sale de la costa norte (y 800) hacia el norte hasta y ≈ 640, y sigue hasta un islote en (2160, 580). Más allá, a ~400 casillas al noreste, la tierra media (x 2280–2560, y 230–620) donde esta página supone Number One Works (lo decide la página del acto IV).
- **Islote de Thornfell:** x 2208–2280, y 1108–1240, con una loma en (2240, 1140). Lo separan de Saltmouth ~100 casillas de agua a la altura y = 1132.

**Apuesta (17 dic 2026, Claude, acto3.md):** zona del acto III en `layout-act3.lua`, `box = {left_top = {x = 1520, y = 620}, right_bottom = {x = 2300, y = 1260}}`. Solapa con la caja sur del acto II solo en la franja x 1520–1620 (Marrow Bank, en Emsbach).

### Sitios y coordenadas

| Sitio | Id | Centro | Huella aproximada | Notas |
| --- | --- | --- | --- | --- |
| Viaducto del estuario | `viaduct` | (1670, 856) | x 1646–1694, banda de 12 | Roto: bajío que se vadea. Lo rehace el pozo Maestro (acto II) |
| Prolongación de la vía vieja (Emsbach → viaducto) | — | — | (1621, 901) → (1634, 878) → (1646, 856) | Vía vieja en ruinas (solo suelo), como la del acto I. **Cambio de integración (17 dic 2026, Claude):** sale del extremo este de la línea de la báscula de Tallyman's Crossing (y = 901, ver [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach)) y no de (1500, 880): cualquier vía este–oeste en Emsbach cruzaría la línea de paso de Tallyman's (x = 1521), que es de la Compañía hasta que despierta |
| Marrow Bank | `marrow` | (1585, 832) | yard x 1540–1622, y 815–850 | Pueblo; apeadero en (1638, 866) desde v0.10.2 (antes (1630, 872), en el agua), sobre la prolongación. Cae dentro del recuadro de Tallyman's pero fuera de sus pasillos `dry`, que son lo único que el motor despeja (ver abajo) |
| Marisma y pozos de Ebbwater (ruina 1) | `ebbwater-wells` | (1752, 740) | x 1712–1800, y 680–815 | Incluye el alambique y el gasómetro |
| Ebbwater | `ebbwater` | (1830, 830) | yard x 1785–1880, y 815–842 | Pueblo; apeadero (1830, 858) tras despertar Halfway Loop |
| Halfway Loop (ruina 3, señales 4) | `halfway-loop` | origen (1894, 852) | vía x 1694–2094, y 845–856 | Origen par. Hay que acortar la especificación (abajo) |
| Cargadero de mineral (ruina 4, cierre) | `staithe` | (2080, 760) | tierra x 2000–2104, y 815–846; muelle x 2104–2110, y 672–846; atraque x 2114–2134, y 650–700 | El muelle va sobre la barra |
| Saint Orrin | `orrin` | (2050, 1075) | yard x 1990–2095, y 1040–1100 | Pueblo principal; apeadero en (2040, 1036) |
| Muelle de Saint Orrin (ruina 2) | `orrin-quay` | (2135, 1040) | tierra x 2100–2168, y 1008–1072; atraque x 2174–2194, y 1000–1064 | Refinería de la costa y petrolero fantasma; desde v0.14.10, pantalán x 2166–2174 y el petrolero en x 2174–2183 |
| Calzada de Thornfell (obra del tablón) | `thornfell-causeway` | (2155, 1132) | x 2104–2206, banda de 12 | Tablón en (2096, 1126) |
| Thornfell | `thornfell` | (2240, 1175) | yard x 2204–2256, y 1150–1212 (v0.10.2; antes x 2212–2272, y 1145–1215, que se salía del islote) | Pueblo vacío, en la loma del islote |
| Puerta hacia el acto IV | `works-gate` | (2100, 645) | extremo de la barra | Lo de más allá es del acto IV ([acto4.md](acto4.md#dónde-está)) |

**Puntos de caída de las cápsulas del epílogo** (final «Give it to the villages», [epilogo-impl.md](epilogo-impl.md#paso-6b-give-it-to-the-villages)), campo `drop` de cada pueblo en `layout-act3.lua`. Posición nominal; la real es la libre más cercana en tierra (`find_non_colliding_position`, radio 12), y el e2e del epílogo la comprueba:

| Pueblo | `drop` nominal |
| --- | --- |
| Saint Orrin | (2020, 1090), al oeste del almacén |
| Marrow Bank | (1560, 840) |
| Ebbwater | (1860, 828) |
| Thornfell (si está repoblado) | (2240, 1195) |

Ramal viejo a Saint Orrin (en ruinas, lo construye el jugador): (1960, 856) → (1975, 950) → (2010, 1020) → (2040, 1036).

### Menas

| Mena | Centro | Radio | Cantidad | Para qué |
| --- | --- | --- | --- | --- |
| Crudo (4 pozos de la ruina) | (1735, 705), (1765, 715), (1740, 745), (1772, 752) | 1 pozo | 165.000 cada uno (55 %: 5,5/s por bomba) | La ruina 1; el cuarto es el del hueco |
| Crudo (del jugador) | (1730, 665), (1758, 660), (1786, 672), (1798, 705), (1808, 732) | 1 pozo | 600.000 cada uno (200 %) | Dentro de la marisma |
| Crudo (del jugador) | (1962, 836), (1996, 834) | 1 pozo | 600.000 (200 %) | Franja baja junto a la orilla norte. **Cambio (18 dic 2026, Claude, v0.10.2):** antes (1962, 818) y (1996, 822), que en las casillas reales caen en el agua; bajan a tierra |

No hay hierro, cobre ni carbón en Saltmouth: el carbón viene de Emsbach (1,2M, al otro lado del viaducto) y el hierro de Cwm Doran. **Apuesta (17 dic 2026, Claude, acto3.md):** así el acto obliga a mover mercancía por tren a lo largo del Valle, que es lo que el cargadero pone a prueba.

### Mapa guardado

**Hecho en v0.10.2:** el mapa guardado cubre ya los actos I a IV ([mapa.md](mapa.md#mapa-guardado-en-el-escenario)); ver [Terreno en el juego](#terreno-en-el-juego-v0102). Lo que sigue es el plan de entonces: el mapa guardado en el escenario cubría los actos I y II con 256 casillas de margen; Saltmouth quedaba en su mayor parte fuera. Al añadir `layout-act3.lua` a `bake.py` hay que rehornear (unos 20 MB en git por las tres copias) y pasar todos los e2e. **Apuesta (17 dic 2026, Claude, integración):** se hornea una sola vez para los actos III y IV juntos (caja hasta x ≈ 2.800, y 100–1.300), en el mismo PR que los dos `layout-act*.lua`, aunque el acto IV se construya después. El viaducto y la calzada de Thornfell se rompen como el estrecho de Ermita: agua profunda propia que no admite pilares de vía elevada (`toc-ermita-deep-water` o una copia), con un bajío vadeable en el viaducto.

### Terreno en el juego (v0.10.2)

**Apuesta (18 dic 2026, Claude, tramo 7 de [prototipo.md](prototipo.md)).** Tendido en `layout-act3.lua` y `scripts/act3/terrain.lua`, sin ruinas ni pueblos: solo el suelo y los sitios reservados. Todo se midió sobre las casillas generadas (servidor sin ventana), no solo sobre la elevación, y eso movió varias cosas de las tablas de arriba:

- **Marisma de Ebbwater:** en Factorio 2.1 el agua poco profunda y el barro (`water-shallow`, `water-mud`) llevan la capa `water_tile`, así que no admiten bombas de crudo ni el propio crudo. Se aplica la salida que preveía esta página: la marisma es **tierra mojada con charcas**. Una elipse de borde irregular centrada en (1758, 720), 64 × 84 casillas de radio, donde el agua pasa a hierba y tierra oscuras (`grass-4`, `dirt-6`), con charcas de barro y agua poco profunda lejos del crudo (5 casillas) y fuera de la caja de los pozos, y un borde de agua poco profunda. Los 11 pozos de crudo están puestos (4 de la ruina, 165.000; 7 del jugador, 600.000) y en cada uno cabe una bomba de crudo.
- **Estuario:** toda el agua de la caja x 1626–1722, y 770–980 se cambia por una copia que se ve igual pero no admite relleno ni pilares de vía elevada (`toc-company-water`, `toc-ermita-deep-water` y el bajío). Sin la copia, la franja de agua normal de y ≈ 885 dejaba cruzar con relleno, y cambiarla por agua profunda dibujaba un borde recto en el agua. Los trenes solo cruzan por el viaducto.
- **Viaducto:** bajío vadeable de 12 casillas de ancho de (1646, 856) a (1694, 856), más 12 por cada lado. La vía vieja llega en terraplén desde la báscula de Tallyman's ((1621, 901) → (1634, 878) → (1646, 856)) y sigue hasta x 1694, donde empezará Halfway Loop.
- **Apeadero de Marrow Bank:** pasa a (1638, 866), junto a la vía vieja y sobre su terraplén. En (1630, 872) había agua y quedaba a 6 casillas de la vía.
- **Terreno ganado al mar** (`made`): el cargadero (x 2000–2104, y 815–846), el muelle de Saint Orrin (x 2100–2168, y 1008–1072) y el extremo este de Halfway Loop (x 2077–2094) caen en parte sobre el agua de la orilla: se rellenan con tierra (`dirt-4`), como un muelle que la Compañía construyó mar adentro. Su borde recto es el del muelle.
- **Atraque del cargadero** (x 2114–2134, y 650–700): en él asoma un banco de arena (34 casillas) que se draga (`dredge`) para que los barcos tengan agua.
- **La barra:** en las casillas reales es agua normal, no un bajío que se pise. La vieja línea de la barra, de la orilla del cargadero (2084, 842) a `works-gate` (2100, 645) por x ≈ 2104, es un bajío vadeable de 12 casillas de ancho; el muelle del cargadero irá encima. La calzada del acto IV sigue desde ahí.
- **Calzada de Thornfell:** hundida, bajío vadeable de 12 casillas de ancho de (2104, 1132) a (2206, 1132), para que se llegue a pie («a pie a todas partes», [mapa.md](mapa.md)); la obra del tablón la rehará con vía.
- **Thornfell:** el islote mide x ≈ 2200–2272 en y 1150 y se estrecha al sur; el recinto reservado queda en x 2204–2256, y 1150–1212 (antes x 2212–2272, y 1145–1215).
- **Ramal a Saint Orrin:** explanación en ruinas (camino de piedra) de (1960, 858) a (2040, 1036).
- **Sitios reservados** (campo `sites`): cada caja en tierra seca y sin árboles, rocas ni acantilados; los dos atraques en agua; los apeaderos y los tablones en tierra; `works-gate` vadeable. Las placas de récord del acto III también quedan en tierra.
- Nada de esto pisa los sitios de los actos I y II: ruinas, pueblos, apeaderos, el puente de Emsbach, los pasillos de Tallyman's Crossing (la vía vieja sale del extremo de su báscula, a propósito) y las placas. Marrow Bank está dentro del recuadro de Tallyman's, fuera de sus pasillos, como estaba previsto.
- Se llega andando de Emsbach a Marrow Bank, a los pozos, a Saint Orrin, a Thornfell, al cargadero y al recinto de Number One Works.

Lo comprueba `python3 -m tools.factorio.e2e_act3` (comprobación 1 de [Pruebas](#pruebas), más las de arriba).

| <img src="../art/screens/act3-terrain/viaduct.png" width="300" alt="Bajío del viaducto"> | <img src="../art/screens/act3-terrain/coast.png" width="300" alt="La barra hacia Number One"> |
|---|---|
| _El bajío vadeable del viaducto cruza el estuario; la vía vieja llega en terraplén desde Tallyman's (v0.10.2, vista del mapa)_ | _La barra: bajío desde la orilla del cargadero hasta `works-gate` y el promontorio de Number One Works (v0.10.2, vista del mapa)_ |

## Cómo se abre el acto

**Apuesta (17 dic 2026, Claude, acto3.md):** contrato con el acto II. Al despertar el pozo Maestro (m26) se reconstruye el viaducto del estuario (terraplén con vía recta, como la calzada que rehace el plano inclinado) y se activa el acto III: tableros de Marrow Bank, Saint Orrin y Ebbwater, capítulo III de la guía. La vía del viaducto se queda a 6 casillas del extremo oeste de Halfway Loop (tope en x 1688): un tren del jugador no puede meterse en la vía única mientras corren los trenes fantasma. Despertar Halfway Loop pone el trozo que falta.

**Apuesta (17 dic 2026, Claude, integración):** todo el acto III se construye dormido al crear el mundo (y en partidas viejas al actualizar, si la zona está libre), como el acto IV, para que Saltmouth se pueda visitar a pie antes. Orden dentro de `act3.setup`: primero Halfway Loop (`engine.place` despeja su pasillo), después lo demás. Antes de eso Saltmouth se puede visitar vadeando el bajío del viaducto, pero los pueblos tienen el tablón apagado («Waiting for the line») y las ruinas no cuentan atasco. Si el acto II decide otra cosa, lo único que esta página necesita es un evento `act3.open()`.

Las etapas 4 (piezas) de Grindle Row y Low Kessick también se abren con `act3.open()`; ver [Pueblos](#pueblos).

### La entrada en el juego (v0.11.0)

Tramo 8 del orden de construcción ([prototipo.md](prototipo.md#pendiente)). Código: `scripts/act3/init.lua` (`setup` en su versión 1, `open`, `tick`, el giro LIVE), `layout-act3.lua` (campos `entry_x`, `viaduct_rail`, `halfway`, `villages`), `scripts/act2/village.lua` (los pueblos del acto III, la etapa 4 y las manías), `scripts/goals.lua` (capítulo del acto III). Textos en `locale/*/act3.cfg`. Lo que se hizo distinto de lo de arriba, todo **apuesta (18 dic 2026, Claude, acto3.md «La entrada en el juego»)**:

- **Se abre desde `act3.tick`** cuando el pozo Maestro está despierto, no desde el propio Maestro: así también se abre en las partidas viejas que ya lo tenían despierto.
- **El viaducto:** al abrirse, el bajío del viaducto pasa a terraplén (tierra con lecho de piedra) y se tiende vía recta en y = 853 (la línea principal de Halfway Loop) de x 1641 a 1687, con un tope de muro de piedra en x 1689. Las vías del viaducto no se pueden desmontar (son de la Compañía), igual que la calzada del plano inclinado. Despertar Halfway Loop quita el tope y pone las tres vías que faltan (x 1689–1693): queda una línea de Emsbach al extremo este de la vía única.
- **Halfway Loop se construye dormida** (campo nuevo `held` del motor de señales: sin trenes fantasma, la caseta dice «Asleep: no Company train runs here until the old viaduct across the estuary is rebuilt», sin reloj de atasco) y `act3.open()` la suelta (`engine.release`). Si el jugador ya tenía algo en su pasillo en una partida vieja, no se pone y `/toc-status` lo dice. La caseta queda en un claro: al ponerla se quitan los árboles y las rocas de su alrededor y entre ella y la vía (en el bosque de Saltmouth no se veía ni se llegaba a ella).
- **Cifras de Halfway Loop acortada:** las de arriba movidas una casilla donde hacía falta para que las vías caigan en centros impares: `W_JOIN = −161`, `E_SWITCH = 141`, señales de la Compañía en −89, trenes fantasma desde ±181. La caseta de señales está al sur de la vía, en (1894, 868). Vale también para el patio de señales.
- **Pistas xH1 y xH2 a los 10 y 20 min** (la regla de ahora para todas las pistas), no a los 20 y 40, y solo con Automated rail transportation investigada.
- **Etapa 4:** un pueblo en la etapa 3 crece tras usar 600 panes, solo con la costa abierta; antes, el almacén dice que es su última etapa hasta que llegue la línea, y las piezas no salen en «más adelante». Los pueblos del acto II no tienen cuarta fila de casas.
- **Manías:** la flota de Saint Orrin entra por primera vez 30 min después de abrirse el acto (luego cada 40, 10 min en puerto); su aviso solo sale tras la primera entrega. Marrow Bank paga sus cuentas cada 20 min desde que se abre el acto. Las dos tienen su señal en el tablón (`F`, `B`) y su línea en el almacén.
- **Metas del acto III** (en la ventana de metas, `scripts/goals.lua`, claves `a3-*` de `goals.cfg`, no de `guide.cfg`): cruzar a Saltmouth, despejar Halfway Loop, un tren a Saint Orrin (bloqueada hasta que despierte Halfway Loop; hecha con m28), y dos opcionales: Marrow Bank (etapa 2) y piezas para los pueblos (bloqueada hasta que un pueblo llegue a la etapa 3). El capítulo sustituye al del acto II cuando este acaba, o mientras el jugador está en el viaducto o al otro lado (las metas del acto II que queden se cuentan en una línea). Hechas con marca verde, bloqueadas en gris con su motivo. Marcas en el mapa: la vía vieja hasta el viaducto, la explanación del ramal de Saint Orrin y el carbón de Emsbach. El empujón a los 8 min junto a la caseta dormida dice que se pase el ratón por la caseta, que cuenta cómo falló la prueba; nunca qué señal falta. Las metas de las ruinas 1, 2 y 4 y de Thornfell llegan con sus tramos.
- **m27** al cruzar x 1695 dentro de la caja del acto III; **m28** por el primer tren del jugador parado a menos de 30 casillas del cartel de Saint Orrin (o, de respaldo, al llegar Saint Orrin a la etapa 2); **m29** en la etapa 2 tras m28; **m30** tras 300 ladrillos más. La cabecera LIVE es «RELAY 7 · ● LIVE» con el punto en rojo, y el botón de la radio usa `graphics/icons/relay-radio-live.png` (un punto rojo sobre el icono de siempre; boceto para arte).
- **Placas de récord:** ninguna en este tramo; las del acto III llegan con los tramos 9 y 10.
- **Depuración:** `/toc-goto saltmouth|viaduct|halfway|marrow|orrin`; `/toc-wake halfway` despierta el Maestro si hace falta, abre el acto y despierta Halfway Loop.

| <img src="../art/screens/act3-0.11.0/viaduct.png" width="300" alt="Viaducto reconstruido"> | <img src="../art/screens/act3-0.11.0/halfway-loop.png" width="300" alt="Halfway Loop"> | <img src="../art/screens/act3-entry/viaduct.png" width="300" alt="Viaducto, vista del mapa"> |
|---|---|---|
| _El viaducto rehecho al abrirse el acto: terraplén con vía recta sobre el estuario (v0.11.0)_ | _Halfway Loop despierta, con un tren fantasma en la vía única y la caseta de señales al sur (v0.11.0)_ | _El viaducto y el extremo oeste de Halfway Loop (v0.11.0, vista del mapa)_ |

| <img src="../art/screens/act3-entry/halfway-loop.png" width="300" alt="Halfway Loop, vista del mapa"> | <img src="../art/screens/act3-entry/marrow-bank.png" width="300" alt="Marrow Bank"> | <img src="../art/screens/act3-entry/saint-orrin.png" width="300" alt="Saint Orrin"> |
|---|---|---|
| _Halfway Loop entera, con el apartadero en medio (v0.11.0, vista del mapa)_ | _Marrow Bank junto al viaducto, todavía «Waiting for the line» (v0.11.0, vista del mapa)_ | _Saint Orrin, el puerto, con su ramal en ruinas desde el norte (v0.11.0, vista del mapa)_ |

### El petróleo en el juego (v0.11.1)

Tramo 9 del orden de construcción ([prototipo.md](prototipo.md#pendiente)): los pozos de Ebbwater, Ebbwater, el muelle de Saint Orrin y la llave Fluid wagon. Código: `scripts/act3/wells.lua` y `scripts/act3/quay.lua` (nuevos), `scripts/act3/init.lua` (`setup` en su versión 2), `data-act3.lua` (nuevo), `layout-act3.lua` (campos `wells`, `quay` y el pueblo `ebbwater`), `scripts/act2/village.lua` (el combustible propio de un pueblo), `scripts/goals.lua`, `scripts/lib.lua` (`lib.watch` con `needs` y `held`, `lib.pipe_line`). Textos en `locale/*/act3.cfg` y `the-old-company.cfg`. Lo que se hizo distinto de lo de arriba, todo **apuesta (18 dic 2026, Claude, acto3.md «El petróleo en el juego»)**:

- **Recetas propias de la Compañía.** En 2.1 una máquina no hace una receta que su fuerza no ha investigado («Recipe not researched»), y el alambique y la refinería son del jugador. Llevan copias ocultas de `basic-oil-processing` y `advanced-oil-processing` (`toc-company-basic-oil`, `toc-company-advanced-oil`), siempre conocidas y en una categoría (`toc-company-refining`) que solo tienen esas dos máquinas. Al despertar admiten también cualquier receta de petróleo que el jugador conozca. La patente Marsh wells da su +10 % a las recetas de siempre, no a las copias.
- **Los pozos.** Las tres bombas de la Compañía son decorado con el dibujo de la bomba de crudo (`toc-company-pumpjack`, sin hover propio más allá de su descripción); el script mete 16,5/s de crudo en el alambique. El hueco es su propia marca, `toc-gap-well`, con la descripción del hueco (qué sale, adónde va, que necesita corriente propia) en vez de `toc-gap-3x3`. Un anillo de tubo de la Compañía rodea el pozo vacío (x 1770,5–1774,5, y 750,5–754,5): la bomba del jugador se conecta mire hacia donde mire. Del anillo baja un tubo hasta la entrada de crudo del alambique, que mira al sur en (1752,5, 802,5); el gasómetro va pegado a su salida de gas, en (1751,5, 806,5), no en (1772, 804).
- **El alambique trabaja dormido** (no `lib.sleep`): bloqueado, con su estado al pasar el ratón: «Running at 83 %: it takes 16.7 crude oil a second. It never ran on three wells». Ebbwater quema 10 de gas por segundo del gasómetro, dormido o despierto, para que el alambique nunca se pare por gasómetro lleno (el diseño decía 60/min de decorado, que lo llenaría en 2 h).
- **Despierta** con la ventana móvil de 60 s (≥ 11,4 ciclos/min). Como la bomba empieza a medio minuto de una ventana al 82 %, en la prueba despierta a los 50 s, no a los 60–75.
- **Las farolas de gas** de la calle de Ebbwater (y 824,5) son `toc-gas-lamp`, lámparas sin energía que se encienden al anochecer; dormidas son `toc-dead-lamp`. Al despertar, el alambique, el gasómetro y los tubos pasan a ser operables (siguen sin poder minarse, como las demás ruinas).
- **Pistas xW1/xW2** con `lib.watch(..., {needs = "oil-gathering", held = acto cerrado})`: el reloj cuenta desde que la ruina está encontrada **y** la investigación hecha y el acto abierto, lo último que pase. xW2 ya no nombra la pieza ([radio-guion.md](radio-guion.md#pistas-y-avisos-del-petróleo-apuesta-18-dic-2026-claude-v0111)).
- **El muelle**, en otras posiciones (las de arriba no cabían en la tierra ganada al mar, x 2100–2168, y 1008–1072): refinería mirando al norte en (2130,5, 1046,5); tanque de crudo (20.000) en su entrada de crudo (2132,5, 1050,5); agua de la Compañía (tubería de agua infinita, como en el acto I) en su entrada de agua; petróleo pesado por tubo al tanque de (2124,5, 1042,5); petróleo ligero al tanque lleno de (2129,5, 1041,5); gas por tubo hasta la conducción del pueblo, a lo largo del muelle, en (2101,5, 1034,5), que quema 20/s. El hueco (`toc-gap-quay`) está en (2129,5, 1037,5), con el tubo del tanque ligero a un lado, otra tubería de agua al otro y la conducción de gas justo encima: una planta química mirando al sur con craqueo de ligero toma ligero y agua y echa su gas en la conducción.
- **El petrolero** es un rectángulo oscuro con su nombre sobre el atraque (x 2177–2186) durante 1 min cada 4: se lleva hasta 2.000 de petróleo pesado, dormido o despierto. Sin brazo de carga ni sprite propio. **Histórico:** desde v0.14.5 es un barco dibujado en Blender, y desde v0.14.10 atraca en un pantalán con su brazo de carga (ver abajo, «El pantalán del petrolero»).
- **La refinería dice** «Stopped: Output full. The light oil tank has had nowhere to go since the Company left…» en rojo; los tanques llevan su nombre escrito en el suelo («Light oil», «Heavy oil (the tanker takes it)»…) en vez de hover propio.
- **La llave Fluid wagon** se muestra cuando el muelle cuenta como encontrado (45 casillas, `lib.watch`) y se da al despertar. Su texto de disparo pasa a «Wake Saint Orrin quay».
- **Ebbwater** (pueblo, x 1785–1880, y 815–842; apeadero en (1830, 858)): campo nuevo `fuel` en su definición. Pide combustible sólido donde los demás piden carbón, en todas las etapas: 10/min en las etapas 1 y 2 y 30/min desde la 3, 3 de Confianza cada uno (desde v0.11.3, 20/min a 1,5 desde la 3); crece a la etapa 2 tras 300. El carbón que se le deje se queda en el almacén y lo dice una vez («won't burn Company coal, not since the marsh fire»). Su línea del almacén dice qué quema y, hasta tener Oil processing, que eso es lo que lo da. Tres filas de cinco casas y una cuarta de dos.
- **Partidas viejas:** `setup` versión 2 construye los pozos, el muelle y Ebbwater en las partidas de v0.11.0, salvo donde el jugador ya tenga algo suyo en el sitio (se cuentan los tres sitios antes de construir nada, porque las farolas de los pozos están en el patio de Ebbwater); `/toc-status` dice «not placed» y su meta cuenta como hecha. Revisión (18 dic 2026, Claude): una ruina que no se construyó cuenta como despierta en cuanto se abre el acto y da lo suyo (la patente Marsh wells, o la llave Fluid wagon, que si no se quedaba cerrada para siempre), y así se destapan las placas que esperan por ella. Probado con una partida real de v0.11.0 con un cofre en el muelle.
- **Antes de abrir el acto** (revisión, 18 dic 2026, Claude): los pozos y el muelle no despiertan aunque el alambique o la refinería vayan a pleno, y la llave Fluid wagon no se enseña aunque se haya pasado por el muelle; cuentan en cuanto se abre, para que la historia llegue en orden.
- **Metas del acto III:** «Wake the Ebbwater Wells» (gris con «Needs research: [Oil gathering]» hasta tenerla; marca en el hueco), «Wake Saint Orrin quay» (gris hasta Advanced oil processing; desde v0.11.3, hasta la patente Marsh wells: ver «Tras la novena ronda») y la opcional «Ebbwater» (gris hasta Oil processing; hecha en la etapa 2). El empujón de los 8 min en las dos ruinas dice «The marked spot is what's missing. Hover it.»; el reloj del empujón vuelve a cero al cambiar de meta. El texto del final ya no dice que las ruinas de Saltmouth faltan: faltan el cargadero y Thornfell.
- **Placas:** la del plástico (`plastic-1`) se destapa sola al despertar los pozos (ya estaba en `record-list.lua`), y m32 queda en la tabla de radio; las del hormigón y la vía, al despertar el muelle.
- **Depuración:** `/toc-goto wells|quay|ebbwater`, `/toc-wake wells|quay`.

| Lo que no se hizo | Por qué |
| --- | --- |
| Hover propio de cada bomba y tanque («Company well · Crude oil out: 5.5/s») | La descripción de la entidad y el texto en el suelo dicen lo mismo sin un estado por entidad |
| Brazo de carga y sprite del petrolero | Arte; el rectángulo con nombre basta para el prototipo. **Hecho:** el sprite en v0.14.5 (Blender) y el pantalán con el brazo de carga en v0.14.10 |
| Prueba 5 (bomba sin corriente o en otro pozo) y 8 (combustible sólido en el muelle) | La condición mide la máquina de la Compañía, no lo que haya en el hueco; quedan para la partida a ciegas |

#### El pantalán del petrolero (v0.14.10)

**Apuesta (20 dic 2026, Claude, acto3.md):** el juez a ciegas vio el petrolero flotando a unas 8 casillas del muelle, sin nada que lo uniera a tierra ([captura de v0.14.7](../art/screens/ships/orrin-quay-tanker_z05.jpg)). Ahora atraca en un **pantalán de la Compañía** y el petróleo pesado llega a él por un tubo que se ve:

- **El pantalán** (`toc-prop-jetty`, Blender, en la capa `floor`): un estribo de hormigón en el borde del muelle (x 2166–2168), un caballete de madera con barandilla sobre el agua (x 2168–2171) y una cabeza de hormigón con defensas y bolardos (x 2171–2173,6, y 1041–1048), con una caseta. Por él va el tubo del petróleo pesado, con una válvula de compuerta, hasta el pie de un **brazo de carga**.
- **El brazo de carga** se dibuja aparte, encima del barco: desplegado sobre el colector del petrolero mientras está en puerto (`jetty-arm-out`) y recogido sobre su columna cuando se ha ido (`jetty-arm-stowed`). Así se lee cuándo carga.
- **El atraque**, más cerca: el casco en x 2174–2183, y 1033,5–1061,5 (era x 2177–2186, y 1012–1040), con el costado de babor a una casilla de la cabeza y el colector en la línea del tubo (y 1044,5).
- **El tubo, de verdad:** un tubo de la Compañía en la salida sur del tanque de pesado (2125,5, 1044,5) y una **tubería subterránea de la Compañía** (`toc-jetty-pipe`, una copia de la tubería subterránea que llega a 45 casillas) de (2126,5, 1044,5), bajo la refinería y el muelle, a (2167,5, 1044,5), donde sale el tubo del pantalán. Bloqueada como las demás piezas de la ruina; despierta con ella. Va bajo tierra para no partir el muelle: el jugador sigue teniendo el suelo libre para lo suyo, y solo se ven las dos bocas. Bajo tierra tiene su propia categoría de conexión (`toc-jetty-pipe`): una tubería subterránea que el jugador ponga en esa línea ni le roba el enlace a la de la Compañía ni recibe su petróleo pesado.
- **El acertijo no cambia.** El petrolero sigue siendo un fantasma de script que se lleva hasta 2.000 de pesado del tanque cada 4 minutos; el tubo solo hace que se vea por dónde. El tanque de pesado gasta una de sus cuatro conexiones en él (le quedan dos libres). Lo que el jugador conecta (la planta química en el hueco, tubos o bombas a los tanques) funciona igual; `e2e_act3` lo comprueba.
- **No se movió el barco a la orilla** sin más: aunque el acertijo lo permitía (el barco no es una entidad), un barco pegado a tierra seguía sin tubo y el muelle es tierra ganada al mar sin cantil; el pantalán explica el atraque y el tubo a la vez.
- **Partidas viejas:** al cargar se ponen el pantalán, el brazo y el tubo (donde haya algo del jugador en la casilla de una boca, esa pieza no se pone y el pantalán se dibuja igual; el tubo del tanque tampoco se pone si al oeste o al sur tiene un tubo del jugador, que se uniría a él y podría mezclar fluidos), y el petrolero en puerto se vuelve a dibujar en el atraque nuevo (`storage.jetty_art` 1, `quay.after_jetty`).

Cómo se ve: [arte.md](arte.md#pantalán-del-petrolero-v01410-20-dic-2026-claude).

| <img src="../art/screens/act3-0.11.1/wells-asleep.png" width="300" alt="Pozos dormidos"> | <img src="../art/screens/act3-0.11.1/wells-awake-ebbwater.png" width="300" alt="Pozos despiertos y Ebbwater"> | <img src="../art/screens/act3-0.11.1/quay-tanker.png" width="300" alt="Muelle y petrolero"> |
|---|---|---|
| _Los pozos de Ebbwater dormidos: el anillo de tubo alrededor del pozo vacío y el tubo que baja al alambique (v0.11.1)_ | _El alambique despierto y, abajo a la derecha, las casas de Ebbwater (v0.11.1)_ | _El muelle de Saint Orrin con la refinería, los tanques y el petrolero: un rectángulo con su nombre sobre el atraque (v0.11.1)_ |

| <img src="../art/screens/act3-oil/wells-footing.png" width="300" alt="Hueco del pozo"> | <img src="../art/screens/act3-oil/wells-still.png" width="300" alt="Alambique"> | <img src="../art/screens/act3-oil/orrin-quay.png" width="300" alt="Muelle de Saint Orrin"> | <img src="../art/screens/act3-oil/ebbwater.png" width="300" alt="Ebbwater"> |
|---|---|---|---|
| _El hueco del pozo (`toc-gap-well`) dentro de su anillo de tubo (v0.11.1, vista del mapa)_ | _El tubo del anillo al alambique y su gasómetro (v0.11.1, vista del mapa)_ | _La refinería del muelle con sus tubos, sobre la tierra ganada al mar (v0.11.1, vista del mapa)_ | _Ebbwater: tres filas de casas y su apeadero junto a la vía (v0.11.1, vista del mapa)_ |

### El cierre en el juego (v0.11.2)

Tramo 10 del orden de construcción ([prototipo.md](prototipo.md#pendiente)): el cargadero de mineral, la llave Production science pack, m31–m35, Thornfell y su calzada, xTh, el final del acto III y el acto IV visto de lejos. Código: `scripts/act3/staithe.lua` y `scripts/act4/wall.lua` (nuevos), `scripts/act3/init.lua` (`setup` en su versión 3, m31, xTh), `scripts/act2/works.lua` (obras con su propia función de terreno y la calzada), `scripts/act3/terrain.lua` (`restore_causeway`), `scripts/act2/village.lua` (Thornfell), `scripts/goals.lua`, `scripts/lib.lua` (`place_area` de `thornfell-causeway`, `works-gate`, `nocauseway` y `gate`), `data-act3.lua`, `layout-act3.lua` (campo `staithe` y el pueblo `thornfell`), `key-list.lua`. Textos en `locale/*/act3-close.cfg`. Lo que se hizo distinto de lo de arriba, todo **apuesta (18 dic 2026, Claude, acto3.md «El cierre en el juego»)**:

- **Sin cinta ni cargadores.** El script pasa el mineral de las tolvas al carbonero (o al mar) una vez por segundo, 8 cada vez. La reserva es lo que cabe en las dos tolvas (2 × 1.000, solo mineral de hierro, con filtro en cada hueco). Un barco tarda 125 s en llenarse; la ventana de la marea dura 131 s.
- **La volcadora lee lo que había en los cables el segundo anterior** (el valor que el script escribió en el mareógrafo y el reloj), y el carbonero sigue ese mismo valor: atraca justo cuando una volcadora cableada solo al mareógrafo vuelca.
- **El carbonero no zarpa al llenarse:** se queda atracado hasta que baja la marea, y la volcadora no le echa más de 1.000 ni tira nada mientras está atracado. Sin barco, lo que vuelca va al mar (salpicadura y contador). Cuenta como bueno el barco que zarpa con 1.000 y sin nada tirado desde que zarpó el anterior; tres seguidos lo despiertan, solo con el acto abierto. En la prueba despierta a los 19 min de cablear el mareógrafo.
- **El cable del reloj:** el reloj está en (2101,5, 843,5), en la raíz del muelle; su cable rojo va por 21 postes de la Compañía (x 2104,5, cada 8 casillas) hasta la volcadora. Todos están bloqueados menos el último, junto a la volcadora: se arregla quitando ese poste (con él se va el cable) y llevando un cable del mareógrafo a la volcadora. Los postes no llevan corriente. Con los dos cables, T se suma y tira mineral.
- **El tablero del muelle** es `stone-path` (x 2103–2110, y 672–846), no una baldosa propia. El carbonero es un barco dibujado en Blender (`toc-prop-ship-collier`, v0.14.5) en el atraque (x 2116–2132, y 656–696), como el petrolero (`toc-prop-ship-tanker`); al cargar se ve mineral en sus cuatro bodegas, una más por cada cuarto. El mareógrafo y el reloj son una esfera en su pilar con la aguja en T (la cifra, al pasar el ratón); el cable cortado del mareógrafo es una línea roja con un rollo de cable al pie. Hasta v0.14.5: rectángulos, la T escrita encima y una barra que subía y bajaba ([arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude)).
- **Lo que dicen:** la volcadora, al pasar el ratón, lo que leen sus cables, si hay carbonero y cuánto lleva, lo tirado desde el último barco y cuántos van seguidos («2 of 3»); el mareógrafo y el reloj, su T. Sus descripciones dicen qué hace cada uno. Ningún texto dice qué cable hay que cambiar: m34 dice que se mire a qué está cableado el mareógrafo. El mareógrafo dice «Nothing is wired to it» («No tiene nada cableado»): es lo que se ve, no la solución, y se queda (**apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146)).
- **Pistas m33 y m34** a los 10 y 20 min, como xW y xQ (no a los 20 y 40), con `lib.watch(..., after = {"orrin-quay"}, {needs = "circuit-network", held = acto cerrado o Halfway Loop dormida})`. La primera cartografía el cargadero.
- **Despierto:** la llave Production science pack, las placas `engine-1` y `copper-2` (ya en `record-list.lua`), m35, las tolvas siguen abiertas y la volcadora sigue cargando carboneros (sumidero de mineral). La vía de la Compañía por la barra se tiende recta en x = 2091, de y 647 a 845 (100 tramos), sobre terraplén; el jugador la une a Halfway Loop con su propia curva.
- **La puerta de Number One se abre** (`act4.open_gate()` en `scripts/act4/wall.lua`): la tapia del acto IV (x 2330–2490, y 290–550, 831 piezas de muro de piedra bloqueadas), su postigo abierto en (2330, 510) y la puerta se construyen ya en este tramo, para que se vea desde el final del cargadero. La puerta son 8 piezas de 1 × 1 (`toc-works-gate`), no 4 de 1 × 2. Al abrirse se quitan; la vía que entra por y = 528 llega con el acto IV.
- **Thornfell** (centro (2232, 1160), recinto x 2204–2256, y 1150–1212): las cuatro filas de casas se construyen desde el principio, oscuras. Hasta que se rehace la calzada su tablón dice «Empty» y su almacén que no vive nadie desde que la Compañía cortó los trenes. Con la calzada, quiere carbón a 20/min en las etapas 1 y 2 y lo demás como los otros pueblos. Cada etapa enciende una fila desde la primera entrega. Crece solo tras 30 min seguidos con algo de todo lo que pide su etapa todavía en el almacén; al quedarse sin algo, el reloj vuelve a cero y lo dice una vez. Señal `K` del tablón: minutos seguidos. xTh con la primera entrega.
- **La calzada** es una obra más de `works.lua` (1.000 de Confianza; 6.000 desde v0.11.3, tablón en (2096, 1126), un minuto de obra): el bajío pasa a terraplén con lecho de piedra y vía recta en y = 1131, y se talan los árboles del islote entre el final de la calzada y el recinto de Thornfell, para que la curva hasta su apeadero no sea un trabajo de leñador (**apuesta, 18 dic 2026, Claude, revisión**: en la captura la vía acababa metida en el bosque). El tablón no deja pedirla hasta que se abre la costa («Waiting for the line»). Las obras llevan ahora su propia función de terreno y un mensaje de radio opcional.
- **m31** salta con el jugador en Saltmouth a menos de 200 casillas de Thornfell y cartografía el islote y la calzada; la meta opcional de Thornfell está gris hasta oírla.
- **Metas:** «Load three colliers at the ore staithe» (gris hasta que el muelle de Saint Orrin y Halfway Loop están despiertos; flecha a la volcadora, marcas en las tolvas y en las menas de hierro; línea con barcos seguidos, mineral en las tolvas y lo tirado; el empujón dice que se pase el ratón por la volcadora) y la opcional «Thornfell (optional)» (al tablón de la calzada, luego al almacén; hecha en la etapa 4).
- **El final del acto III:** cuando están hechas todas las metas no opcionales, una nota («Act III is done») y el texto del final, que señala Number One Works al otro lado del estrecho. Un minuto después la ventana pasa al acto IV, con una meta, «Go into Number One Works» (`a4-cross` de [acto4.md](acto4.md#la-guía-capítulo-del-acto-iv)), con flecha a la puerta y marcas en el final de la barra y el postigo. Se cumple al entrar en el recinto con la puerta abierta; entonces la ventana dice que hasta ahí llega esta versión. Las metas opcionales del acto III que queden se cuentan debajo.
- **m35 dice «The gate's open»** y la puerta se abre de verdad, aunque dentro no haya nada todavía.
- **Partidas viejas:** `setup` versión 3 construye el cargadero, Thornfell y la tapia salvo donde el jugador tenga algo suyo en el sitio (contado antes de construir); un cargadero que no se construyó cuenta como despierto al abrirse el acto, da la llave y abre la puerta de Number One (si no, la meta del acto IV no se podría cumplir nunca).
- **Depuración:** `/toc-goto staithe|tipple|thornfell|causeway|number-one`, `/toc-wake staithe|causeway`, `/toc-tide <0-100>` (fija la marea; sin número vuelve a correr). `/toc-status` dice el estado del cargadero, de la calzada y de la tapia.

| Lo que no se hizo | Por qué |
| --- | --- |
| Cinta del muelle, cargadores y vía muerta de la Compañía | El script mueve el mineral; la reserva son las tolvas |
| Sprite del carbonero y del mareógrafo | Arte; el rectángulo y la barra bastan para el prototipo |
| Pruebas 12 (los dos cables) y 14 (tolvas vacías) | La 11 y la 13 cubren las dos ramas del script; quedan para la partida a ciegas |
| La vía de la Compañía por la puerta y el recinto por dentro | Son del acto IV |

| <img src="../art/screens/act3-0.11.2/staithe-awake-tipple.png" width="300" alt="Cargadero despierto"> | <img src="../art/screens/act3-0.11.2/thornfell-causeway.png" width="300" alt="Calzada de Thornfell"> | <img src="../art/screens/act3-0.11.2/number-one-gate-open.png" width="300" alt="Puerta de Number One"> |
|---|---|---|
| _La cabeza del muelle del cargadero despierta: la volcadora, el mareógrafo y el carbonero en el atraque (v0.11.2)_ | _La calzada de Thornfell rehecha con vía hasta el islote despejado (v0.11.2)_ | _La puerta de Number One abierta en el muro: el paso hacia el acto IV (v0.11.2)_ |

### Tras la novena ronda (v0.11.3)

Un veterano jugó a ciegas desde el inicio del capítulo del acto III (v0.11.2) unos 70 min: 5 de las 10 metas, diversión 6/10. Se paró ante el muelle de Saint Orrin, que pedía Advanced oil processing (toda la ciencia azul) sin decirlo hasta pasar el ratón. Todo **apuesta (19 dic 2026, Claude, acto3.md «Tras la novena ronda»)**, con las decisiones de diseño delegadas por Jorge:

- **El muelle no pide la ciencia azul.** La patente Marsh wells (los pozos de Ebbwater) trae ahora, además de su +10 %, el craqueo de petróleo ligero de la Compañía (`toc-company-light-oil-cracking`, copia de `light-oil-cracking`, en planta química): con Oil processing, que sale sola al picar crudo, y los pozos despiertos, el muelle se puede despertar. Advanced oil processing sigue valiendo, mucho más tarde. Encaja con el acto: el dibujo de la refinería del muelle está en la marisma, y los trenes llevan el crudo y las mercancías a la costa. Descartado: una oficina de dibujo que abarate la escalada (otra máquina más) y una receta barata sin historia.
- **La meta del muelle lo dice antes:** «Wake Saint Orrin quay» está gris con «opens when the Ebbwater Wells wake: the Company's drawing for this refinery is on the marsh» hasta tener la patente (o Advanced oil processing), luego con Oil processing si falta, y su texto dice que lo que necesita viene de la marisma, sin nombrar la pieza. Las pistas xQ1/xQ2 cuentan desde la patente o Advanced oil processing (`lib.watch` con `needs` en lista: vale cualquiera). La lista de investigaciones de la meta de los pozos enseña la cadena que falta hasta Oil gathering (`GO.chain`: cada una tras las que espera, hasta 8).
- **El viaducto, en los dos sentidos.** Las señales fijas de los extremos de Halfway Loop solo eran de un sentido (hacia el este en la del viaducto, (1729,5, 854,5)), y la Compañía no deja quitarlas: con la ruina despierta un tren no podía volver al oeste por el viaducto y nada lo decía. Al despertar, cada una lleva al lado otra para el sentido contrario, del jugador (`act3.pair_end_signals`; una partida con Halfway Loop ya despierta las recibe al cargar, `setup` versión 4). Descartado: un texto que lo explique (era un fallo, no un acertijo).
- **Halfway Loop pide que los trenes se crucen.** Quitar las tres señales del medio dejaba la línea con un solo tren cada vez (las señales fijas hacían de bastón) y la prueba pasaba sin poner una señal. Ahora la prueba solo pasa si al menos 3 parejas de trenes este-oeste se cruzan donde la vía es doble (`must_pass` en `geo.halfway_loop_spec`); si no, «Last test: no two trains passed each other in the loop». Ver [ruinas-senales.md](ruinas-senales.md).
- **Las palancas se ven:** cada señal que ocupa una palanca lleva su número en el suelo («Lever 2») mientras la ruina duerme, y la caseta dice dónde está cada una. El veterano leyó «Levers in use: 1 of 4» y no encontró la cuarta, junto a una curva. Las señales fijas de la Compañía no cuentan, estén donde estén.
- **Las metas obligatorias van primero:** una meta opcional (Marrow Bank) ya no se queda en la ventana mientras hay una obligatoria abierta (los pozos); el botón «Next goal >» enseña otra meta abierta del acto con su texto, su flecha y su marca, y esa se queda hasta hacerla o elegir otra.
- **Ebbwater desde la etapa 3** quema el doble de combustible sólido (20/min), no el triple, a 1,5 de Confianza cada uno, como el carbón de la etapa 3 tras la octava ronda ([pueblos.md](pueblos.md#tras-la-novena-ronda-ebbwater-y-la-calzada-apuesta-19-dic-2026-claude-v0113)).
- **La calzada de Thornfell cuesta 6.000** (era 1.000): el veterano llegó a la costa con 4.815 y la pagó sin pensarlo (tenía 8.100 poco después).
- **La marca «To the coast»** del final de Tallyman's se quita al cruzar a Saltmouth (antes se quedaba para siempre).
- **Laboratorios sin paquetes de ciencia:** aviso nuevo en «Reminders» ([prototipo.md](prototipo.md)).
- **Capítulo del acto III en el arnés:** la base de la Cápsula tiene ahora ciencia roja y verde automática y algo de mena entrando ([herramientas.md](herramientas.md)).

Código: `data-act3.lua` (la receta y la patente), `scripts/goals.lua` (`a3_current`, `GO.chain`, `GO.on_gui_click`), `scripts/act3/init.lua` (`pair_end_signals`, `setup` versión 4), `scripts/act3/quay.lua`, `scripts/signals/engine.lua` (`must_pass`, `lever_signals`), `scripts/signals/geo.lua`, `scripts/act2/village.lua`, `layout-act3.lua`, `scripts/reminders.lua`, `scripts/lib.lua`.

**Histórico (sustituido en v0.11.3):** «Wake Saint Orrin quay» gris hasta Advanced oil processing; craqueo y combustible sólido de petróleo ligero solo con Advanced oil processing; Ebbwater a 30/min y 3 de Confianza desde la etapa 3; la calzada de Thornfell a 1.000.

### Letreros (v0.14.5)

**Apuesta (19 dic 2026, Claude).** Los nombres del acto III van en letreros de la Compañía, no en letras en el aire ([arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)): el viaducto («The estuary viaduct (broken)» hasta que se rehace; luego, al despertar Halfway Loop, «The line runs on from the viaduct» junto al hueco), Saltmouth, los pozos de Ebbwater, el muelle, el aviso del tanque de pesado («Heavy oil (the tanker takes it)»; el crudo y el ligero ya llevan con Alt el icono de su fluido), el gas del muelle, el cargadero, los cobertizos, el telégrafo, Thornfell y Marrow Bank; la calzada de Thornfell, «(broken)» hasta que se rehace, junto a su tablón (segunda revisión: el primer corte la dejaba en el agua). El mareógrafo y el reloj del telégrafo llevan cada uno una esfera con aguja (0–100, marca roja en T 60), con la cifra al pasar el ratón (tercera pasada, 19 dic 2026; antes un letrero «T = 9»). El viaducto y la calzada dicen solo su nombre; «broken» o «rebuilt», al pasar el ratón. El carbonero y el petrolero se dibujan como barcos; el carbonero lleva una barra de carga en la cubierta en vez de «Collier 0/1000».

| Escena | Antes (0.14.0) | Después (v0.14.5) |
| --- | --- | --- |
| Caseta de Halfway Loop: marco de palancas, lámpara y chapas con número | <img src="../art/screens/maptext/a3-halfway-loop-lever-tags-before.jpg" width="300" alt="Halfway Loop, antes"> | <img src="../art/screens/maptext/a3-halfway-loop-lever-tags-after.jpg" width="300" alt="Halfway Loop, después"> |
| Tanques del muelle de Saint Orrin | <img src="../art/screens/maptext/a3-orrin-quay-tanks-before.jpg" width="300" alt="Muelle de Saint Orrin, antes"> | <img src="../art/screens/maptext/a3-orrin-quay-tanks-after.jpg" width="300" alt="Muelle de Saint Orrin, después"> |
| El carbonero en el cargadero | <img src="../art/screens/maptext/a3-staithe-collier-before.jpg" width="300" alt="El carbonero, antes"> | <img src="../art/screens/maptext/a3-staithe-collier-after.jpg" width="300" alt="El carbonero, después"> |
| La calzada rota de Thornfell | <img src="../art/screens/maptext/a3-thornfell-broken-causeway-before.jpg" width="300" alt="Calzada de Thornfell, antes"> | <img src="../art/screens/maptext/a3-thornfell-broken-causeway-after.jpg" width="300" alt="Calzada de Thornfell, después"> |

_Antes: la partida de 0.14.0 a 960×600, letras en el aire. Después: la cuarta pasada a 1920×1080, zoom 1, con Alt (v0.14.5)._

## Recorrido y horas

**Apuesta (17 dic 2026, Claude, acto3.md):** orden recomendado; la guía lo sigue, pero los pozos se pueden hacer antes que Halfway Loop. **Cambio de integración (17 dic 2026, Claude):** Halfway Loop pasa delante, porque es la única entrada en tren a Saltmouth (el viaducto acaba en su tope) y el primer tren a Saint Orrin (m28) va por ella. Así la curva sube: señales (ya conocidas del acto II) → petróleo → refino avanzado → circuitos y reserva.

| Hora | Qué pasa | Radio |
| --- | --- | --- |
| 15:00 | Viaducto abierto; el jugador cruza a Saltmouth | m27 |
| 15:00–16:00 | Halfway Loop (señales); la vía única pasa a ser del jugador | xS4 |
| 16:00–17:00 | Carbón de Emsbach a Marrow Bank y Saint Orrin; primer tren a Saint Orrin | m28 (LIVE) |
| 16:30–18:00 | Investiga Fluid handling y Oil gathering; despierta los pozos de Ebbwater; el primer crudo minado dispara Oil processing | xW |
| 16:30 | Ve Thornfell desde el muelle de Saint Orrin | m31 |
| 17:30–21:00 | Plásticos, azufre, circuitos avanzados, ciencia azul; Saint Orrin en etapa 2 | m29 (pregunta 3), m30 |
| 21:00–22:00 | Advanced oil processing; despierta el muelle; llave Fluid wagon | xQ |
| 22:00–25:00 | Mineral de Doran por tren hasta el cargadero; tres carboneros llenos; llave Production science pack | m33, m34 (si se atasca), m35 |
| Secundaria | Calzada y repoblación de Thornfell, 3–5 h | xTh |

Récord del acto: la placa del plástico (m32), ver [Récords](#récords).

## Ruina 1: los pozos de Ebbwater (Ebbwater Wells)

**Apuesta (17 dic 2026, Claude, acto3.md):** la primera ruina del petróleo enseña dos cosas pequeñas: el alambique de la Compañía bebe 20 de crudo por segundo y tres bombas no llegan; y que la pieza que falta está detrás de una investigación, que la ruina dice cuál es.

### Qué hay

| Pieza | Entidad | Posición | Estado dormida | Al pasar el ratón |
| --- | --- | --- | --- | --- |
| 3 bombas de la Compañía | `toc-company-pumpjack` (entidad de decorado animada con el dibujo de una bomba de crudo, no una bomba de verdad; no se puede minar ni abrir) | (1735, 705), (1765, 715), (1740, 745) | El script mete 5,5/s de crudo por cada una en la entrada del alambique (`fluidbox.insert` cada 60 ticks) | «Company well · Crude oil out: 5.5/s» |
| Pozo vacío (el hueco) | `toc-gap-3x3` sobre el crudo (1772, 752), con un tubo de la Compañía que acaba junto a él | (1772, 752) | — | «Empty well · Crude oil below · A machine is missing: crude in from the ground, crude out to the Company pipe · Needs research: [technology=oil-gathering] · The Company poles here are dead: bring your own power» |
| Tubería sobre pilotes | tubos de la Compañía (bloqueados) | de los pozos a (1752, 800) | — | Tubo normal |
| El alambique | `toc-ebbwater-still` (refinería 5×5, receta fija `basic-oil-processing`, energía nula) | (1752, 802) | Trabaja al 82 %, «Input low: crude oil 16.5/20 per s» | «Ebbwater still · In: crude oil 20/s · Out: petroleum gas · Running at 82 %» |
| Gasómetro | `toc-gas-holder` (depósito 3×3 de 25.000) | (1772, 804) | Se va llenando | «Gas holder · Petroleum gas 3,120/25,000» |
| Farolas de gas de Ebbwater | `toc-dead-lamp` en la calle | calle de Ebbwater | Apagadas | Pasan a lámparas al despertar |

Una lectura de hover de la refinería con su porcentaje es nueva; el resto ya existe en el acto I (`custom_status`, descripción en locale).

**Cambio de integración (17 dic 2026, Claude):** las bombas de la Compañía no pueden ser bombas de crudo de verdad. Las ruinas se crean en la fuerza del jugador (`lib.make`), y en 2.1 Oil processing se investiga sola al minar crudo (`research_trigger = {type = "mine-entity", entities = {"crude-oil"}}`, comprobado en `data/base/prototypes/technology.lua` de 2.1.25): tres bombas de la Compañía trabajando la darían al abrir el acto, sin que el jugador hiciera nada. Por eso son decorado y el crudo lo pone el script. El primer crudo de verdad lo saca la bomba del jugador.

### El acertijo

- El alambique (receta básica: 100 de crudo cada 5 s) necesita 20/s. Las tres bombas viejas dan 16,5/s (82 %).
- Falta la cuarta bomba en el pozo vacío. La del jugador, en ese crudo de 55 %, da 5,5/s: 22/s en total.
- Para fabricarla hace falta investigar Fluid handling y Oil gathering (roja y verde; Fluid handling pide Automation 2 y Engine). El hueco y la meta de la guía lo dicen. Oil processing solo se completa por su disparador si Oil gathering ya está investigada, que es justo lo que pide la bomba.
- La bomba del jugador necesita su propia electricidad: en la marisma hay agua para una bomba costera y un motor de vapor, o se tira un tendido desde Emsbach.
- Al bombear su primer crudo, el disparador normal de Factorio investiga Oil processing. La ruina da el petróleo sin regalarlo.
- Fallar: una bomba en otro pozo de la marisma funciona, pero no está unida al tubo de la Compañía; la guía y el hover del hueco siguen diciendo que falta. Nada se rompe.

### Despierta

El alambique completa al menos 11,4 ciclos por minuto (95 % del pleno, 12/min) durante 60 s seguidos. Se comprueba cada 60 ticks con `products_finished` en una ventana móvil de 60 s.

### Recompensa

- **Patente «Marsh wells»** (`toc-patent-marsh-wells`, «Recovered from Ebbwater Wells»): +10 % de productividad en `basic-oil-processing` y `advanced-oil-processing` (`change-recipe-productivity`).
- Las tres bombas, el alambique y el gasómetro pasan al jugador (operables; el alambique ya puede cambiar de receta).
- Se encienden las farolas de Ebbwater (el gas del gasómetro alimenta un consumo por script de 60/min, solo decorado).
- Radio xW. Ebbwater puede empezar a recibir combustible sólido.
- Placa del récord del plástico (`plastic-1`) junto al alambique, fuera de la caja de la ruina («Coast refinery» en [records.md](records.md) pasa a ser el alambique de Ebbwater).

### Cómo se llega

m27 cartografía la marisma; la guía (meta «Wake the Ebbwater wells») pone flecha y marca en el pozo vacío. Si Oil gathering no está investigado, la meta muestra «Needs research: Oil gathering» con el icono, y el reloj de atasco no corre. Pistas xW1 (20 min) y xW2 (40 min).

## Ruina 3: Halfway Loop (ruina de señales 4)

**Apuesta (17 dic 2026, Claude, acto3.md):** Halfway Loop ([ruinas-senales.md](ruinas-senales.md), ya construida y probada en el patio) es la vía única de la costa, desde el viaducto hasta el cargadero, con el apartadero a mitad, frente a Ebbwater. Encaja con m27 y con la historia del bastón de latón (xS4). Longwall Crossing es un cargadero de carbón: se propone para Emsbach (acto II), no aquí.

- **Origen:** (1894, 852), par. Vía principal en y = 853 (Y = 1), apartadero y espuelas en y = 849 (N = −3).
- **Hay que acortarla:** la especificación actual tiende vía de −281 a 281 (562 casillas) y en la costa caben 400. Cambiar en `geo.halfway_loop_spec`: línea de −200 a 200; `W_JOIN = −160`, `E_SWITCH = 140`, espuela este hasta 190, señales fijas en ±165, señales de la Compañía en −90 (los dos sentidos), salida del apartadero igual (13 y −15); trenes fantasma desde ±180 hasta ∓185; `area` ±170 × ±40. Revisar el horario (`timetable`) para que los trenes sigan encontrándose en el medio y pasar `e2e_signals`.
- **Lo que despeja el motor (cambio de integración, 17 dic 2026, Claude):** hoy `engine.place` destruye todas las entidades y convierte en hierba toda el agua de `spec.footprint or spec.area` (`scripts/signals/engine.lua`). Con `area` ±170 × ±40 eso borraría el almacén de Ebbwater (y 815–842), las tolvas y los cobertizos del cargadero y la vía muerta (y 842), y secaría la orilla norte. Halfway Loop lleva `footprint = {{-205, -9}, {205, 7}}` (y 843–859) y el campo `dry` de [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach) con ese mismo pasillo. El motor solo despeja y cuenta señales dentro de `dry` cuando existe; `area` queda para la cercanía y los trenes fantasma.
- **Palancas:** 4. Solución: mover las dos señales del medio a las entradas del apartadero (igual que en el patio).
- **Despierta:** 12 trenes sin choques, ninguno espera más de 90 s (`limit_s = 90`, como ahora).
- **Hover y pista visual:** la caseta de señales y las palancas como en Hollow Cross; la etiqueta del bastón (`clue-token`) junto a las señales del medio.
- **Recompensa:** sus vías pasan a la fuerza del jugador y quedan como línea real desde el viaducto hasta el cargadero, con el apartadero (hay que comprobar que el motor de señales puede hacerlo; si no, `reward` tiende vía nueva encima). Se pone el trozo de vía que falta entre el viaducto y la línea (x 1688–1694). Radio xS4.
- **Cuándo aparece:** se construye dormida al crear el mundo, la primera del acto III (ver [Cómo se abre el acto](#cómo-se-abre-el-acto)); los trenes fantasma solo corren tras `act3.open()` y con el jugador a menos de 110 casillas, como Hollow Cross. Cuenta como encontrada a 45 casillas.
- **Pistas:** xH1 (20 min) y xH2 (40 min), nuevas. En el juego, a los 10 y 20 min (ver [La entrada en el juego](#la-entrada-en-el-juego-v0110)).

## Ruina 2: el muelle de Saint Orrin (Saint Orrin Quay)

**Apuesta (17 dic 2026, Claude, acto3.md):** la refinería de la costa enseña la regla que más atasca con el petróleo: una refinería con proceso avanzado se para si una sola de sus tres salidas no tiene adónde ir. La conservera que el mapa del 15 dic ponía en el acto III se funde aquí: las conservas ya las abrió Low Kessick en el acto II.

### Qué hay

| Pieza | Entidad | Posición | Estado dormida | Al pasar el ratón |
| --- | --- | --- | --- | --- |
| Depósito de crudo del último petrolero | `toc-quay-tank` (3×3, 25.000) | (2112, 1020) | 20.000 de crudo (lo bastante para despertar; después hay que traerlo) | «Crude oil 20,000/25,000 · Last cargo» |
| Bomba costera de la Compañía | bomba costera bloqueada al mar | (2168, 1030) | Funciona | Normal |
| Refinería de la costa | `toc-coast-refinery` (5×5, receta fija `advanced-oil-processing`, energía nula) | (2128, 1030) | Parada: «Output full: light oil» | «Coast refinery · In: crude 20/s, water 10/s · Out: heavy, light, gas · Stopped: light oil has nowhere to go» |
| Tanque de fuel (petróleo pesado) | `toc-quay-tank` | (2146, 1022) | Con sitio | Normal |
| Brazo de carga y petrolero | `toc-bunker-arm` en (2170, 1022); `toc-ghost-tanker` (sprite sobre el agua, x 2174–2194) | — | El petrolero viene cada 4 min y se lleva hasta 2.000 de pesado | «Company tanker · Takes heavy oil · Next in 3:10» |
| Tanque de petróleo ligero | `toc-quay-tank` | (2146, 1040) | **Lleno: 25.000/25.000** | «Light oil 25,000/25,000 · Outlet: to the empty footing» |
| El hueco | `toc-gap-3x3` entre el tanque ligero y la tubería de gas, con un tubo de agua al lado | (2146, 1054) | — | «A machine is missing: light oil in, water in, out to the gas main · Needs research: [technology=advanced-oil-processing]» |
| Tubería de gas a Saint Orrin | tubos de la Compañía | hasta (2080, 1060) | — | — |
| Gasworks de Saint Orrin | `toc-gas-main` (depósito 2×2; el script le quita hasta 1.200 de gas por minuto) | (2080, 1060) | Gasta lo que le llegue | «Town gas main · Saint Orrin burns 1,200 gas/min» |

### El acertijo

- La refinería (100 de crudo + 50 de agua → 25 pesado, 45 ligero, 55 gas cada 5 s) se para porque el tanque de petróleo ligero está lleno. El pesado lo saca el petrolero y el gas lo quema el pueblo: el hover de cada tanque lo enseña.
- En el hueco cabe cualquier cosa que gaste petróleo ligero a 540/min o más: una planta química con craqueo de ligero (lo previsto: su gas va a la tubería del pueblo, que lo quema) o una con combustible sólido de petróleo ligero y un insertador que saque el combustible. La condición mide la refinería, no la receta.
- Craqueo y combustible sólido de petróleo ligero llegan con Advanced oil processing (ciencia azul). El hueco y la guía lo dicen. (Histórico desde v0.11.3: la patente Marsh wells trae el craqueo de la Compañía con Oil processing; ver [Tras la novena ronda](#tras-la-novena-ronda-v0113).)
- Fallar: una planta con una receta que no gasta ligero se queda sin ingredientes con su icono; se quita sin perder nada.

### Despierta

La refinería completa al menos 10,8 ciclos por minuto (90 % del pleno, 12/min) durante 60 s seguidos (`products_finished`, ventana móvil). Con 20.000 de crudo da para ~16 min.

### Recompensa

- **Llave Fluid wagon** (`lib.grant_tech("fluid-wagon")`). Se muestra cuando el muelle cuenta como encontrado (45 casillas): `ruin = "orrin-quay"` en `key-list.lua` y un `finder` en `control.lua`.
- El muelle pasa al jugador (refinería operable con su receta fija quitada; tanques operables). El petrolero sigue viniendo y se lleva petróleo pesado: sumidero útil para quien no quiera craquear.
- Placas del récord del hormigón (`concrete-1`, «Harbour wall») y del mejor año de la vía (`rail-2`, [records-impl.md](records-impl.md#actos-iii-y-iv-sitios-de-las-páginas-de-esos-actos)) en el malecón, junto a (2130, 1074), fuera de la caja de la ruina.
- Radio xQ. Ya se puede llevar crudo de Ebbwater en vagones cisterna.

### Cómo se llega

Saint Orrin está en m27 (cartografía el pueblo y el muelle). Meta de la guía «Wake Saint Orrin quay», bloqueada con «Needs research: Advanced oil processing» hasta tenerla (desde v0.11.3, hasta que despiertan los pozos de Ebbwater: [Tras la novena ronda](#tras-la-novena-ronda-v0113)).

## Ruina 4 (cierre): el cargadero de mineral de Saltmouth (Saltmouth Ore Staithe)

**Apuesta (17 dic 2026, Claude, acto3.md):** el último acertijo del acto junta circuitos (ya devueltos en el acto II) con demanda variable. La Compañía intentó gobernar la carga con un reloj; el mar tiene su propio horario. Se arregla cableando el mareógrafo, y después hay que tener mineral de reserva para cuando sube la marea.

### Qué hay

| Pieza | Entidad | Posición | Al pasar el ratón |
| --- | --- | --- | --- |
| Cobertizos de carga (decorado) | `toc-loader-sheds` | (2030, 828) | «Ore loader sheds» (aquí va la placa del récord del motor) |
| Vía muerta de la Compañía | vía vieja en ruinas | y = 842, x 2000–2056 | — |
| 2 tolvas | `toc-staithe-bunker` (contenedor 3×3, 20 huecos, **solo mineral de hierro**, operable para meter) | (2062, 836), (2072, 836) | «Staithe bunker · Iron ore only · 0/1,000» |
| Cargadores de las tolvas a la cinta | cargadores de la Compañía (bloqueados) | junto a cada tolva | — |
| Cinta del muelle | cinta amarilla de la Compañía (15/s), bloqueada | de las tolvas a (2107, 840) y al norte por el muelle hasta (2107, 682) | Normal |
| Tablero del muelle | baldosa `toc-pier-deck` | x 2104–2110, y 672–846, sobre la barra | — |
| Postes de telégrafo | postes medianos de la Compañía cada 8 casillas, con un cable rojo del reloj a la volcadora | a lo largo del muelle | «Company telegraph · Carries the clock's wire» |
| Reloj de la Compañía | `toc-staithe-clock` (combinador constante; el script le pone T) | (2100, 846), en la raíz del muelle | «Company clock · T counts 0–100 in 4 min · Wired to the tipple» |
| Volcadora (tipple) | `toc-staithe-tipple` (contenedor 2×2 con conectores de circuito, no operable; el script la vacía) | (2107, 680) | «Tipple · Tips into the ship when T ≥ 60 · Reads T: 37 (red wire) · Spilled this tide: 0» |
| Mareógrafo | `toc-tide-gauge` (combinador constante; el script le pone T) con un cable rojo cortado dibujado hacia la volcadora | (2111, 676) | «Tide gauge · T = tide height, 0–100 · Wire: cut» y una escala que sube y baja (render) |
| Carbonero fantasma | `toc-ghost-collier` (sprite sobre el agua) | x 2114–2134, y 650–700 | «Company collier · Hold 640/1,000 iron ore · Comes in when the tide is up (T ≥ 60), sails when it falls» |

### Las reglas del script

- **Marea:** `T = round(50 + 50 · sin(2π · t / 300 s))`. Ventana con T ≥ 60: 131 s de cada 300.
- **Reloj:** la misma fórmula con periodo 240 s: su ventana dura 105 s y se va desfasando de la marea.
- **Barco:** atraca cuando la marea real sube por encima de 60 y no hay otro; zarpa cuando baja de 60 o cuando lleva 1.000 de mineral.
- **Volcadora:** cada 10 ticks lee T de su red (rojo + verde sumados, `get_signal`). Si T ≥ 60:
  - con barco atracado, pasa hasta 8 de mineral por segundo de su caja a la bodega;
  - sin barco, lo tira al mar (chapoteo, contador «spilled»).

  Si T < 60, no vuelca y la cinta se para detrás.
- **Por qué no basta el reloj:** cablear el reloj nunca llena un barco, porque su ventana (105 s) es más corta que lo que se tarda en llenar uno (125 s), y siempre tira mineral al mar.
- **Ambos cables:** T se suma, la volcadora abre de más y tira mineral.

### El acertijo

1. **Leer:** el hover de la volcadora dice que tira con T ≥ 60 y que lee el cable del reloj; el del mareógrafo, que su cable está cortado; el del barco, que viene con la marea.
2. **Arreglar el cable:** quitar el cable del reloj en el último poste y llevar uno del mareógrafo a la volcadora (3 casillas). Cualquier montaje que haga que la volcadora vea T ≥ 60 justo cuando la marea real está arriba vale, también con combinadores propios.
3. **Tener reserva:** cada barco se lleva 1.000 cada 5 min (200/min de media) y lo carga en 131 s. Las tolvas (2 × 1.000) y la cinta del muelle (~1.200) guardan lo que llega mientras la marea está baja. El mineral tiene que venir de Cwm Doran por tren (~2.200 casillas de vía), y es la prueba logística del acto.

### Despierta

Zarpan tres barcos seguidos con la bodega llena (1.000) y sin una sola unidad tirada al mar durante esas tres mareas. Como el plano inclinado y el pozo Maestro, no es la regla de los 60 s: el mínimo son 15 min.

### Recompensa

- **Llave Production science pack** (`lib.grant_tech("production-science-pack")`). Se muestra al encontrar el cargadero: `ruin = "staithe"` en `key-list.lua` y un `finder`.
- Placas del récord del motor (`engine-1`, «Ore loader sheds») y del mejor año del cobre (`copper-2`) junto a los cobertizos, fuera de la caja de la ruina.
- El cargadero pasa al jugador: sigue cargando barcos, que se llevan mineral sin devolver nada. Sirve como sumidero para batir el récord del hierro.
- Tramo de vía sobre la barra, desde la espuela este de Halfway Loop hasta `works-gate` (2100, 645), por x ≈ 2090, al oeste del muelle (x 2104–2110) y lejos del atraque (x ≥ 2114). Lo que hay más allá (la calzada y la puerta del recinto) es del acto IV.
- Llama a `act4.open_gate()` ([acto4.md](acto4.md#lo-que-necesita-del-acto-iii)): se quitan las piezas de la puerta de la tapia.
- Radio m35 (urgente). Cartografía `works-gate`, la calzada (`nocauseway`) y la puerta (`gate`) del acto IV.

### Cómo se llega

- Meta de la guía «Load three colliers at the ore staithe», que aparece cuando despiertan el muelle y Halfway Loop.
- Pistas m33 (20 min) y m34 (40 min) del guion aprobado. El reloj de atasco cuenta desde que se encuentra, o, si no se ha encontrado, desde que despiertan el muelle y Halfway Loop (`lib.watch(..., after = {"orrin-quay", "halfway-loop"})`). La primera pista lo cartografía.

## Thornfell, el pueblo vacío (secundaria)

**Apuesta (17 dic 2026, Claude, acto3.md):**

- **Dónde:** en la loma del islote frente a Saint Orrin, (2240, 1175). La Compañía cortó los trenes de carbón de la calzada «como escarmiento» (m31), y la calzada se hundió después.
- **Cómo se abre:** m31 salta cuando el jugador está en Saltmouth a menos de 200 casillas de Thornfell (desde el muelle de Saint Orrin se ve). Cartografía el islote y el tablón. Desde ese momento la guía muestra la secundaria «Thornfell (optional)».
- **La obra:** tablón de obras en (2096, 1126), «Thornfell causeway», **1.000 de Confianza** (6.000 desde v0.11.3), mismo código que el puente de Emsbach (`works.lua`). Rehace la calzada con vía recta de (2104, 1132) a (2206, 1132).
- **El pueblo:** 4 filas de casas vacías con las ventanas oscuras (x 2215–2270, y 1150–1210), almacén y tablón como los demás.
- **La manía:** Thornfell recuerda el invierno. Solo sube de etapa tras **30 min seguidos con reserva** de la mercancía de su etapa. Si la reserva llega a cero, el reloj vuelve a empezar; el tablón lo enseña («Kept 12:40 of 30:00»).
- **Demanda:** carbón 20/min; luego ladrillo, pan y conservas, y piezas, como los demás.
- **Crecimiento visible:** cada etapa enciende una fila de ventanas.
- **Recompensa:** un pueblo más con demanda propia; el epílogo lo menciona.
- **Radio:** xTh al volver la primera familia (etapa 1). (Se llamaba xT; cambia porque xT1/xT2 son las pistas de Tallyman's Crossing en [records-impl.md](records-impl.md).)
- Horas: 3–5.

## Pueblos

**Apuesta (17 dic 2026, Claude, acto3.md):** mismo almacén abierto 6×2, tablón de pedidos (combinador constante con lo que falta para 30 min) y filas de casas que `village.lua` ya sabe hacer. Etapas como en [pueblos.md](pueblos.md): 1 carbón, 2 ladrillo, 3 pan y conservas, 4 piezas. Crecen tras 600 unidades de la mercancía de su etapa (Ebbwater, tras 300 de combustible sólido).

| Pueblo | Centro | Etapa 1 | Manía | Señal extra del tablón |
| --- | --- | --- | --- | --- |
| Saint Orrin | (2050, 1075) | Carbón 30/min | **La flota.** Cada 40 min entra la flota y durante 10 min el pueblo gasta el triple de todo. Con la reserva llena de 30 min se aguanta justo. Ensaya en pequeño lo que pide el cargadero | `F` = minutos hasta que entre la flota; 0 mientras está en puerto |
| Marrow Bank | (1585, 832) | Carbón 30/min | **Lleva las cuentas.** La Confianza que gana se apunta en su libro y la paga cada 20 min con un 10 % más | `B` = Confianza apuntada sin pagar |
| Ebbwater | (1830, 830) | **Combustible sólido 10/min** (3 de Confianza) | **No quema carbón de la Compañía** desde el incendio de la marisma: no acepta carbón. Hasta tener petróleo el tablón dice «Waits for solid fuel · Needs [technology=oil-processing]» | — |
| Thornfell | (2240, 1175) | Carbón 20/min | Ver arriba | `K` = minutos seguidos con reserva |

- **Etapa 4 (piezas), para todos:** engranajes 20/min (1 de Confianza) y motores 2/min (10). Se abre en Grindle Row y Low Kessick con `act3.open()`, y en los demás al llegar. En el juego desde v0.11.0: crece tras 600 panes, con el carbón, el ladrillo, el pan y las conservas de la etapa 3 además de las piezas.
- **Saint Orrin, etapa 2:** dispara m29 (pregunta 3).
- **Confianza de entrega:** carbón 1, ladrillo 2, pan 4, conservas 6 (Low Kessick, doble), combustible sólido 3, engranaje 1, motor 10.
- **Obras de Confianza del acto:** solo la calzada de Thornfell. La Confianza que sobre queda para el acto IV.

## Radio

### Mensajes del guion aprobado

**Apuesta (17 dic 2026, Claude, acto3.md):** disparadores exactos, entradas de `scripts/radio-messages.lua`.

| Id | Dispara | Entrada | Revela |
| --- | --- | --- | --- |
| m27 | El jugador entra en Saltmouth (x > 1695 dentro de la caja del acto III) con el acto abierto | `{n = 27, reveal = {"saltmouth", "ebbwater-wells", "orrin", "orrin-quay"}}` | Marisma, Saint Orrin y muelle |
| m28a/b/c | El primer tren del jugador que para en la estación de Saint Orrin (`on_train_changed_state`, tren de la fuerza del jugador, estado `wait_station` en el apeadero). Respaldo: si Saint Orrin llega a la etapa 2 antes, m28 sale entonces | `{n = 28, urgent = true, live = true}`; variante según la respuesta a la pregunta 1 (a, b o silencio) | — |
| m29 | Saint Orrin llega a la etapa 2, y solo después de m28 | `{n = 29, ask = 3}` | — |
| m30a/b/c | Siguiente hito tras m29: Saint Orrin usa 300 ladrillos más (como la pregunta 2) | `{n = 30}`, variante por respuesta | — |
| m31 | A menos de 200 casillas de Thornfell estando en Saltmouth | `{n = 31, reveal = {"thornfell", "thornfell-causeway"}}` | Islote y tablón |
| m32 | Se bate la marca del año del plástico (60/min) | `{n = 32}` | — |
| m33 | 20 min de atasco en el cargadero | `{n = 33, reveal = {"staithe"}, drop_if_awake = "staithe"}` | Cargadero |
| m34 | 40 min de atasco en el cargadero | `{n = 34, reveal = {"staithe"}, drop_if_awake = "staithe"}` | — |
| m35 | Despierta el cargadero | `{n = 35, urgent = true, reveal = {"works-gate", "nocauseway", "gate"}}` | Extremo de la barra, calzada y puerta del recinto (sitios del acto IV) |

- **El giro LIVE:** `live = true` pone `storage.radio.live = true` al entregar m28. La cabecera de la ventana (`ui.cfg`, `radio-title`) pasa de «RELAY 7 · recording» a «RELAY 7 · LIVE» con un punto rojo, y el icono del botón usa `relay-radio-live.png`. No vuelve atrás; las partidas viejas que ya tengan m28 lo reciben al cargar.
- **m32:** el guion lo llama «The oil plate», así que se ata al récord del plástico y no al primer récord cualquiera del acto (cambio pequeño respecto a [records.md](records.md)). Mientras los récords no estén hechos, m32 no sale.
- **Pregunta 3:** botones bajo el mensaje, como las preguntas 1 y 2 (`scripts/act2/ask.lua` sirve tal cual, con `ask = 3`).

### Mensajes nuevos, fuera del guion

**Apuesta (17 dic 2026, Claude, acto3.md):** pistas para las ruinas del acto que el guion dejó sin ellas (la regla común las pide en todas) y avisos de despertar. Textos en `locale/*/radio.cfg`, con su traducción al español a la par; aquí, el inglés.

| Id | Momento | Texto |
| --- | --- | --- |
| xW1 | 20 min en los pozos de Ebbwater | My grandfather kept the Ebbwater wells. Four heads on the marsh, he said, and the still drank from all four or it sulked. The fourth went into the reeds the year of the fire, and nobody dug it out. |
| xW2 | 40 min en los pozos | The still never ran on three wells. Put a fourth head back on the empty footing in the reeds, and bring it your own power; the Company's poles out there have been dead for years. |
| xW | Despiertan los pozos | That's the still breathing again. Ebbwater used to say you could read by its flare at midnight. Don't let them read by it. Just let them cook. |
| xH1 | 20 min en Halfway Loop | The coast line was single track, with a loop halfway for two trains to pass. The drivers carried a brass token, and whoever held it owned the line. The question was always where you waited for it. |
| xH2 | 40 min en Halfway Loop | Nobody waited in the middle of the single line at Halfway. You waited at the ends of the loop, where there was room. The Company put its signals where the line was cheapest. |
| xQ1 | 20 min en el muelle | Saint Orrin's refinery made three things out of every barrel and sold one of them. The harbourmaster said the other two were the Company's problem, until the day they weren't. |
| xQ2 | 40 min en el muelle | The light oil tank on the quay has been full since the Company left, and the refinery won't turn while one of its tanks has nowhere to go. The empty footing beside it is where the Company meant to use it up. |
| xQ | Despierta el muelle | Tankers at Saint Orrin again, or near enough. The quay men called the tank wagons "the black train". You've just given it back to them. |
| xTh | Thornfell, etapa 1 | Smoke from a Thornfell chimney. I've had a glass on that hill for twelve years, and that's the first. Keep it lit. They're counting the days. |

Ritmo: pistas con `drop_if_awake`; xW, xQ y xTh sin `urgent`; mínimo de 10 min entre mensajes, como siempre. xS4 (despertar Halfway Loop) ya existe.

**Cambio de integración (17 dic 2026, Claude):** los ids de los pozos eran xE1, xE2 y xE, y chocaban con xE2, la pista de la plataforma de lanzamiento del epílogo ([epilogo-impl.md](epilogo-impl.md)), y con la serie E1–E9. Ahora son xW1, xW2 y xW (de *wells*). Ids nuevos de los actos III, IV y el epílogo, sin repetir: xW1, xW2, xW, xH1, xH2, xQ1, xQ2, xQ, xTh (acto III); xT1, xT2 (Tallyman's, acto II); xN1 (acto IV); xE2, xU1, xU2 (epílogo).

## Guía: capítulo del acto III

**Apuesta (17 dic 2026, Claude, acto3.md):** la guía de inicio ([prototipo.md](prototipo.md)) pasa a tener capítulos. El del acto III no es una fila de pasos sino la lista de metas abiertas del acto, en la misma ventana:

- La meta actual va arriba, con flecha (a más de 40 casillas) y marca en el mapa. Es la más cercana que no esté hecha ni bloqueada.
- Las hechas salen tachadas.
- Las bloqueadas salen en gris, con su motivo y el icono de la investigación.

Textos en `locale/*/guide.cfg` (`[toc-guide]`, claves `a3-*`). Se quita con el ajuste «Act goals» (`toc-goals`), no con el de la guía de inicio (ver [Lecciones](#lecciones-de-la-prueba-de-juego-que-aplica-esta-página)).

| Meta | Apunta a | Hecha cuando | Bloqueada |
| --- | --- | --- | --- |
| Cross to Saltmouth | Viaducto | El jugador entra en Saltmouth | — |
| Clear Halfway Loop | Caseta de señales | Despierta | — |
| Bring coal to Saint Orrin by train | Apeadero de Saint Orrin | Sale m28 | Aparece cuando despierta Halfway Loop |
| Wake the Ebbwater wells | Pozo vacío | Despiertan | «Needs research: Oil gathering» hasta tenerla |
| Wake Saint Orrin quay | Hueco del muelle | Despierta | «Needs research: Advanced oil processing» (desde v0.11.3: hasta la patente Marsh wells y Oil processing) |
| Load three colliers at the ore staithe | Volcadora | Despierta | Aparece cuando despiertan el muelle y Halfway Loop |
| Thornfell (optional): rebuild the causeway, then keep it supplied | Tablón de la calzada, luego el almacén | Thornfell llega a la etapa 4 | Aparece con m31 |
| Supply Marrow Bank and Ebbwater (optional) | Almacenes | Etapa 2 de cada uno | Ebbwater: «Needs Oil processing» |

**Empujón a los 8 min:** si el jugador lleva 8 min a menos de 60 casillas de una ruina dormida sin que cambie nada, la meta añade «The marked spot is what's missing. Hover it.» y la flecha apunta al hueco. En el cargadero apunta al mareógrafo. Nunca nombra la pieza.

## Llaves, patentes y récords

| Qué | Dónde | Tipo | Detalle |
| --- | --- | --- | --- |
| Oil processing | Primer crudo minado | Disparador normal | Sin candado ([arbol.md](arbol.md)) |
| Marsh wells | Pozos de Ebbwater | Patente | +10 % de productividad en el refino de crudo |
| Fluid wagon | Muelle de Saint Orrin | Llave | `key-list.lua`: `ruin = "orrin-quay"` |
| Halfway Loop | Señales 4 | Vía | La línea de costa pasa al jugador |
| Production science pack | Cargadero | Llave | `key-list.lua`: `ruin = "staithe"` |
| Ciencia azul | Laboratorio | Juego base | Plásticos → circuitos avanzados + azufre → química |

### Récords

**Apuesta (17 dic 2026, Claude, acto3.md):** dónde van las tres placas del acto III de [records.md](records.md).

| Cadena | Placa en | Aparece al despertar |
| --- | --- | --- |
| Plastic bar (60/min, `plastic-1`) | Alambique de Ebbwater | Pozos de Ebbwater; su primera marca dispara m32 |
| Concrete (200/min, `concrete-1`) | Malecón de Saint Orrin | Muelle |
| Rail, mejor año (400/min, `rail-2`) | Malecón de Saint Orrin | Muelle |
| Engine unit (10/min, `engine-1`) | Cobertizos del cargadero | Cargadero |
| Copper plate, mejor año (600/min, `copper-2`) | Cobertizos del cargadero | Cargadero |

Regla común de [records-impl.md](records-impl.md#2-dónde-están-las-placas): cada placa fuera de la caja de su ruina, a 3 casillas del borde, por el lado por el que se llega. El mejor año del hierro (900/min) ya no se abre aquí: pasa al acto IV para que cuadre con m39.

## Cargo Ships: fuera

**Apuesta (17 dic 2026, Claude, acto3.md):** Cargo Ships no entra en el paquete de mods.

- **Rompe la barrera del acto I.** La barca suelta (`indep-boat`) cruza el mar de Ermita con `water_transport`, que hoy no bloquea nada ([mods-prueba.md](mods-prueba.md)). Habría que cerrar esa tecnología o quitar la barca.
- **No encaja con nuestro mar.** Sus vías de agua heredan la capa `toc_slope` y no caben en el agua profunda del Valle sin cambiar cómo cerramos el mar.
- **No es paquete de mods ligero.** Son cinco mods, GPLv3, con tecnologías propias que pueden saltarse las llaves, y Jorge eligió «solo el pack ligero» ([mods.md](mods.md)).
- **El acto no necesita barcos del jugador.** Los barcos del acto son de la Compañía: el petrolero del muelle y los carboneros del cargadero son fantasmas movidos por script, como los trenes fantasma. Dan vida al puerto sin dar al jugador una segunda red de transporte que le quite peso al tren, que es lo que a Jorge le gusta.
- **Se puede reconsiderar después del arco**, para el Space Age normal tras el epílogo.

## Sprites para arte

Todo con el flujo de [arte.md](arte.md) (Blender con base en piezas de Factorio, sin piezas del juego base tal cual).

| Sprite | Tamaño | Base | Notas |
| --- | --- | --- | --- |
| Bomba de crudo de la Compañía, oxidada | 3×3 | bomba de crudo | Animada al despertar |
| Alambique de Ebbwater | 5×5 | refinería | Chimenea con llama (luz) al despertar |
| Gasómetro telescópico | 3×3 | depósito | Campana que sube con el nivel (2–3 frames) |
| Refinería de la costa | 5×5 | refinería | Puede reutilizar el alambique con otro color |
| Tanque del muelle | 3×3 | depósito | Remaches, rótulo «LIGHT»/«HEAVY»/«CRUDE» |
| Brazo de carga | 2×2 | tubo y grúa | Decorado |
| Petrolero fantasma | ~6×20 sobre agua | — | Gris translúcido, como los trenes fantasma; sombra en el agua |
| Gasworks del pueblo | 2×2 | depósito pequeño | — |
| Tolva del cargadero | 3×3 | cofre grande y tolva | — |
| Volcadora (tipple) | 2×2 | brazo, cinta | Rampa inclinada sobre el agua |
| Mareógrafo | 1×1 alto | poste de señal | Escala con aguja; el nivel se dibuja con render |
| Reloj de la Compañía | 1×1 alto | poste | Esfera de reloj |
| Carbonero fantasma | ~6×20 sobre agua | — | Igual que el petrolero, con bodega abierta |
| Cobertizos de carga | 6×4 | decorado | Placa del motor |
| Baldosa del muelle | baldosa | madera | `toc-pier-deck` |
| Casas de pescadores (Saint Orrin) | 7×5 | casas de las terrazas | Colores y tejado de pizarra |
| Casas sobre pilotes (Ebbwater) | 7×5 | casas de las terrazas | Sobre marisma |
| Casas vacías (Thornfell) | 7×5 | casas de las terrazas | Ventanas oscuras y la misma con luz |
| Icono de radio LIVE | icono | `relay-radio.png` | Punto rojo |
| Iconos: patente Marsh wells | icono | — | — |
| Plano del Valle | `graphics/gui/valley-map-{en,es}.png` | `art/map/valley_map.py` | Rehacer con los nombres del acto III |

## En el código

**Apuesta (17 dic 2026, Claude, acto3.md):** cómo se construye, siguiendo el acto II.

- `layout-act3.lua`: caja, sitios, menas, vías viejas, viaducto, calzada, pueblos (filas de casas), coordenadas de esta página.
- `data-act3.lua`: entidades de la Compañía de esta página (energía nula donde se dice), baldosa del muelle, patente Marsh wells.
- `scripts/act3/`:
  - `init.lua`: `setup` versionado como el acto II, `open()` llamado por el pozo Maestro, `tick`;
  - `terrain.lua`: marisma, viaducto, calzada, tablero del muelle, menas;
  - `wells.lua`, `quay.lua`, `staithe.lua`;
  - los pueblos con `village.lua` (más manías: flota, libro, sin carbón, reloj de Thornfell);
  - las obras con `works.lua` (añadir la calzada de Thornfell a `WORKS`).
- Halfway Loop: `engine.place(surface, sig_ruins.halfway_loop, {x = 1894, y = 852})` al principio de `act3.setup`, con la especificación acortada, `footprint` y `dry`; los trenes fantasma se encienden en `act3.open()`.
- Pozos: el crudo de las tres bombas de decorado lo mete el script en el alambique (ver la ruina 1).
- Placa de hueco `toc-gap-3x3` (compartida, ver [epilogo-impl.md](epilogo-impl.md#datos-nuevos-data-stage)).
- Reloj de atasco: `lib.watch` con una condición nueva `needs = "<tecnología>"`, que para el reloj mientras falte esa investigación.
- Llaves: `ruin = "orrin-quay"` y `ruin = "staithe"` en `key-list.lua`, y sus `finders` en `control.lua`.
- Radio: entradas de la tabla de arriba en `radio-messages.lua`; `live` nuevo en `lib` (entrega y cabecera de la ventana).
- Guía: capítulos en `scripts/guide.lua`.
- Revelar: ids nuevos para `lib.reveal` y en `valley_map.py`.
- Textos: `locale/{en,es-ES}/act3.cfg` (sitios, hovers, tablones, manías), `radio.cfg`, `guide.cfg`, `ui.cfg`. `python3 test/locale_check.py` tiene que pasar.
- Depuración (escenario `act-1-debug`): `/toc-goto saltmouth|wells|quay|staithe|orrin|marrow|ebbwater|thornfell|halfway`, `/toc-wake` para las tres ruinas nuevas, `/toc-tide <T>` para fijar la marea en pruebas.
- Mapa guardado: añadir `layout-act3.lua` a `bake.py` y rehornear.

## Pruebas

**Apuesta (17 dic 2026, Claude, acto3.md):** nuevo `python3 -m tools.factorio.e2e_act3`, sin ventana, más cambios en los existentes. Escenarios de prueba en `tools/factorio/test-mod/`, no en el mod.

| # | Comprobación |
| --- | --- |
| 1 | Todo lo de `layout-act3.lua` queda en tierra o en baldosa propia (`create_entity` sin fallos en silencio). **Hecho en v0.10.2** para el terreno y los sitios reservados: sección del terreno de `e2e_act3` (en el juego, sobre el mapa guardado, en vez de ampliar `nauvis_seeds`) |
| 2 | Antes de `act3.open()`: tableros apagados, sin reloj de atasco. Después de despertar el Maestro: viaducto con vía continua de Emsbach a Saltmouth. **Hecho en v0.11.0** (sección de la entrada de `e2e_act3`) |
| 3 | Pozos: con 3 bombas el alambique se queda en el 82 % y no despierta en 5 min. **Hecho en v0.11.1** (sección del petróleo de `e2e_act3`, `--oil`: 90 s dormido al 83 %) |
| 4 | Pozos: bomba del jugador con electricidad en el hueco → despierta en 60–75 s; Oil processing investigada por disparador; patente; xW; farolas encendidas. **Hecho en v0.11.1** (despierta a los 50 s, ver [El petróleo en el juego](#el-petróleo-en-el-juego-v0111); también en `e2e_playthrough`, con la central de vapor del jugador en una charca de la marisma) |
| 5 | Pozos: bomba sin electricidad o en otro pozo → no despierta |
| 6 | Muelle: refinería parada con «output full» al empezar. **Hecho en v0.11.1** |
| 7 | Muelle: craqueo de ligero en el hueco → despierta. **Hecho en v0.11.1** (a los 60 s) |
| 8 | Muelle: combustible sólido de ligero con insertador de salida → despierta |
| 9 | Muelle: `toc-key-fluid-wagon` y `fluid-wagon` investigadas; la llave visible al encontrar el muelle y no antes. **Hecho en v0.11.1** |
| 10 | Halfway Loop acortada: falla con las señales de la Compañía; la solución cabe en 4 palancas y despierta (`e2e_signals`); las vías quedan del jugador. **Hecho en v0.11.0** (`e2e_signals` en el patio y `e2e_act3` en la costa) |
| 11 | Cargadero: con el reloj cableado, tres mareas sin despertar y mineral tirado > 0. **Hecho en v0.11.2** (sección del cierre de `e2e_act3`, `--close`: 8 min con las tolvas llenas, dos barcos a medias, más de 900 tirados) |
| 12 | Cargadero: con reloj y mareógrafo a la vez, mineral tirado > 0 |
| 13 | Cargadero: solo el mareógrafo y tolvas llenas → tres barcos llenos y despierta; llave Production science pack; m35; `works-gate` cartografiada. **Hecho en v0.11.2** (a los 19 min; también la vía de la barra, las placas y la puerta abierta; y en `e2e_playthrough`, con el mineral llevado a mano) |
| 14 | Cargadero: solo el mareógrafo y tolvas vacías → barcos que zarpan a medias, sin despertar |
| 15 | m27 al entrar; m28 con la variante de la pregunta 1 (a, b y silencio) al parar un tren en Saint Orrin; cabecera LIVE; sigue LIVE tras guardar y cargar. **Hecho en v0.11.0:** el silencio jugado entero y las variantes a y b de m28 y m30 elegidas sobre una copia del estado de la radio; sigue LIVE tras guardar y cargar una copia de la partida; m27 en `e2e_playthrough` |
| 16 | Saint Orrin etapa 2 → m29 con botones; m30 con su variante tras 300 ladrillos. **Hecho en v0.11.0** |
| 17 | Flota: el triple de consumo en la ventana; señal `F` del tablón. **Hecho en v0.11.0** |
| 18 | Ebbwater no consume carbón y sí combustible sólido; Marrow Bank paga cada 20 min con el 10 %. **Marrow Bank hecho en v0.11.0**; Ebbwater **hecho en v0.11.1** (y que crece tras 300) |
| 19 | Thornfell: m31 al verlo; la calzada cuesta 1.000 (6.000 desde v0.11.3); el reloj de 30 min vuelve a cero si la reserva se vacía. **Hecho en v0.11.2** (también xTh, la señal `K` y que crece a los 30 min) |
| 20 | Pistas: m33 a los 20 min y m34 a los 40 (**v0.11.2:** a los 10 y 20, hechas); xW1/xW2, xQ1/xQ2 y xH1/xH2 igual; ninguna tras despertar; sin Oil gathering investigada, el reloj de los pozos no corre. **xW1/xW2 y xQ1/xQ2 hechos en v0.11.1**, a los 10 y 20 min |
| 20b | Oil processing no se investiga sola al abrir el acto (las bombas de la Compañía no minan); sí con el primer crudo de la bomba del jugador. **Hecho en v0.11.1** |
| 20c | Halfway Loop: tras `engine.place` siguen existiendo el almacén de Ebbwater, las tolvas y la vía muerta del cargadero; el viaducto acaba en su tope hasta que despierta. **Hecho en v0.11.0** (nada de la ruina en esos sitios; los edificios llegan con sus tramos) |
| 21 | Guía, capítulo III: meta actual con flecha, bloqueos con su investigación, empujón a los 8 min. **En parte en v0.11.0:** `e2e_playthrough` ve el capítulo al cruzar, con Halfway Loop como meta actual, y el del acto II al volver. **v0.11.1:** las metas de los pozos, el muelle y Ebbwater, grises con su investigación y hechas al despertar (`e2e_act3`) |
| 22 | `e2e_progress`: cada meta del acto III se puede fabricar con lo desbloqueado en ese momento, y se llega andando a cada sitio desde Emsbach |
| 23 | `e2e_soak` con los actos I a III despiertos: 120 UPS o más (marea, barcos y gas por script) |
| 24 | `node test/run.js test/keys_test.lua` con las dos llaves nuevas; `python3 test/locale_check.py` |

Después, `e2e_playthrough` ampliado al acto III cuando el acto esté entero.

## Riesgos abiertos

- **Terreno medido por elevación, no por casillas.** Antes de construir hay que comprobar con `nauvis_seeds` y en el juego que cada sitio cae en tierra. El script cambia suelo (marisma, muelle, viaducto, calzada): hay que vigilar que no se borren menas (lección del acto I con `on_chunk_generated`).
- **Edificar en `water-shallow` y `water-mud`** (bombas de crudo en la marisma): **resuelto (v0.10.2):** en 2.1 no se puede (llevan `water_tile`), y la marisma es tierra mojada con charcas ([Terreno en el juego](#terreno-en-el-juego-v0102)).
- **Rehornear el mapa.** **Hecho en v0.10.2** (8,6 MB por escenario, cinco copias contando las del mod de pruebas).
- **Contrato con el acto II.** El viaducto lo restaura el pozo Maestro; si el acto II no lo hace, falta el `act3.open()`. Marrow Bank cae dentro del recuadro de Tallyman's Crossing (origen (1520, 900), [records-impl.md](records-impl.md)), fuera de sus pasillos: depende de que el motor de señales solo despeje y cuente señales dentro de `dry`. Longwall ya no va a Emsbach.
- **Tallyman's dormida corta Emsbach en dos.** Su línea de paso (x = 1521) y la de la báscula (y = 901) atraviesan la isla. Si el jugador tiende su propia vía cruzando una de ellas antes de despertarla, los trenes fantasma pueden chocar con los suyos. Hay que decidir al construir si el cruce se impide (el hover de la caseta lo dice) o se tolera; la ruta de la vía vieja hacia el viaducto evita cruzarlas.
- **Acto IV ya escrito** ([acto4.md](acto4.md)): Number One Works en el promontorio del noreste, calzada desde el final de la barra. Si se mueve, cambian el final de la barra y m35.
- **Halfway Loop acortada.** Hay que volver a ajustar el horario de los trenes fantasma, y comprobar que el motor de señales puede pasar sus vías al jugador.
- **Circuitos en entidades bloqueadas.** Hay que confirmar que el jugador puede conectar y quitar cables en postes y en la volcadora que no se pueden minar ni abrir (en el Maestro se conectan; quitar no está probado). Y que `get_signal` lee bien la red de un contenedor con conectores.
- **Trampa del cargadero:** se puede llevar el mineral a mano (3.000 caben en el inventario a lo largo de tres mareas). No rompe nada, pero se salta la prueba logística.
- **El acertijo del muelle es fácil para un veterano** (craquear es conocido). Se acepta por ser el primer contacto del Valle con el refino avanzado; si Jorge lo resuelve en minutos, la siguiente versión puede llenar también el gasómetro y pedir dos huecos.
- **Llave Production science pack sin sus requisitos del juego base** (módulos de productividad, procesado de materiales 2): la llave la da igual; el árbol puede verse raro.
- **Coste por script:** marea, volcadora cada 10 ticks, gas del pueblo y de las farolas, petrolero. Hay que medirlo con `e2e_soak`, con un presupuesto de 0,3 ms por tick.
- **m28 depende de la pregunta 1:** si el jugador nunca la oyó (Grindle Row sin visitar), sale la variante de silencio. Si Saint Orrin se abastece sin tren, sale con el respaldo de la etapa 2.
- **Récords:** las tres placas y m32 están desde v0.11.1 (se destapan al despertar los pozos y el muelle).
- **Ritmo de radio:** m27, m28, m31 y xW pueden caer en la misma media hora; con 10 min de hueco mínimo, m28 (urgente) adelanta a los demás. Hay que revisarlo en la partida completa.
- **Mensajes nuevos** (xW, xH, xQ, xTh): Jorge no los ha leído; se quedan, **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146). Su español está en `locale/es-ES` (xTh desde v0.11.2: «Humo en una chimenea de Thornfell. Llevo doce años con un catalejo apuntando a esa loma, y es el primero. Que no se apague. Están contando los días.»).
