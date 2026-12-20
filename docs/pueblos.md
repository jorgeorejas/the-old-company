# Pueblos

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»):** todas las apuestas del boceto.

- Resumen original: [The Old Company: decisiones de los pueblos](https://claude.ai/artifact/RU8fPtR2moTS99a8kKzpzg)
- Boceto con simulador de abastecimiento y caducidad: [The Old Company: boceto de los pueblos](https://claude.ai/artifact/FRA8ZC4zhwP5iqEkv7aJ4f) (preguntas `pueblo-*`)

## Decisiones

| Tema | Decisión |
| --- | --- |
| Cómo piden | Consumo continuo cada minuto, con hasta 30 min de reserva; los encargos con plazo quedan para las misiones secundarias |
| Caducidad | Pan 30 min, conservas 3 h; carbón y ladrillo no caducan. Por debajo del 50 % de frescura dan media Confianza |
| Lo podrido | Vuelve en el tren y lo gestiona el jugador |
| Abandono | El pueblo deja de crecer y la radio lo comenta; nunca pierde etapas ni muere |
| Etapas | 4: carbón, ladrillo, pan y conservas, piezas; cada una añade casas y una mercancía |
| Confianza | Moneda común a todos los pueblos; paga reparaciones grandes (puentes, vías, muelle); no se cambia por objetos |
| Señal de circuito | La estación emite, por mercancía, lo que falta para llenar 30 min de reserva |
| Crecimiento visible | Aparecen casas y se encienden ventanas |
| Carácter | Cada pueblo tiene una manía propia (p. ej. solo pan muy fresco, o paga doble por conservas) |
| Nombres | Saint Orrin, Grindle Row, Low Kessick, Marrow Bank, Ebbwater; Thornfell es el pueblo vacío |
| Récords | Ningún récord mide entregas a pueblos ([records.md](records.md)) |

Reparto en el mapa ([mapa.md](mapa.md)): Grindle Row (Cwm Doran) y Low Kessick (Samar) en el acto II; Saint Orrin (puerto), Marrow Bank (Emsbach) y Ebbwater (marisma) en el acto III; Thornfell vacío en una loma sobre la costa (misión secundaria).

Árbol tecnológico ([arbol.md](arbol.md)): Grindle Row en la etapa 2 abre «Company bakery»; Low Kessick abre «Company cannery».

## Descartado

- Pedidos sueltos como base de la demanda.
- Pueblos que bajan de etapa o se vacían.
- Lo podrido que desaparece, o un vagón rechazado entero.
- **Histórico: trenes vistos a 100 casillas (apuesta de v0.9.9, sustituida en v0.9.10).** Un tren contaba como llegado de lejos si se le había visto a 100 casillas o más del cartel del apeadero desde que salió de su zona de 60 casillas (`HALT_FROM`). Un lazo local junto al pueblo nunca llegaba y nada decía por qué: en la séptima ronda un tren con 1.200 ladrillos se quedó sin descargar. Lo sustituye «solo trenes que vienen de otra parada».

## En el prototipo (acto II, apuestas)

Grindle Row está construido en Cwm Doran (centro en (690, 8) tras el traslado a Nauvis): almacén abierto 6×2 y tablón de pedidos (combinador constante con lo que falta). **Apuestas sin confirmar:** carbón 30/min; etapa 2 tras 600 de carbón (ladrillo 20/min, calle nueva cuyo nombre sale de la pregunta 2 de la radio); Confianza 1 por carbón y 2 por ladrillo, todavía no se gasta en nada. Ver [prototipo.md](prototipo.md).

| <img src="../art/screens/act2-guide/grindle-row.png" width="440" alt="Grindle Row"> | <img src="../art/screens/act2-guide/low-kessick.png" width="440" alt="Low Kessick"> |
|---|---|
| _Grindle Row desde arriba: casas en ruinas, el almacén y la costa (v0.9.7)_ | _Low Kessick: ocho casas, el almacén y la línea (v0.9.7)_ |

### Gasto de la Confianza

**Decidido (16 dic 2026, Jorge en tarjeta):** tablón de obras con botón. Junto a cada obra grande rota de la Compañía hay un tablón; al acercarte, una ventana dice la obra, su precio en Confianza y cuánta tienen los pueblos. «Ask the villages» la gasta y una cuadrilla la rehace en un minuto. La primera obra es el puente de Emsbach (1.500, apuesta; 4.000 desde v0.10.1, ver «Tras la octava ronda»). Descartado: obra automática al llegar al precio, y Confianza como peaje para despertar ruinas.

<img src="../art/screens/jugable/works-board.png" width="600" alt="Tablón de obras del puente de Emsbach">

_El tablón de obras del puente de Emsbach: la obra, su precio en Confianza y el botón para pedírsela a los pueblos (v0.9.4)_

### Low Kessick y la etapa 3 (apuestas)

Low Kessick (Samar) es el segundo pueblo: mismo almacén y tablón, 3 filas de casas, abre la patente de la conservera en la etapa 2. Manías propuestas: Low Kessick deja luz en todas las ventanas y paga doble por las conservas; Grindle Row quiere el pan fresco (media Confianza por debajo del 75 %). Etapa 3 = pan (10/min, 4 de Confianza) y conservas (5/min, 6); desde v0.9.9 la etapa 3 gasta más (ver «Tras la quinta ronda»). Detalle y recetas en [prototipo.md](prototipo.md).

### Lo que el pueblo dice que quiere (apuesta, 17 dic 2026, Claude, v0.9.7)

Tras la tercera ronda de partidas a ciegas: los dos jugadores llegaron a Grindle Row y no supieron qué quería (dieron con el carbón probando), cuándo crecería ni para qué servía la Confianza; los dos hornearon pan en la etapa 2, que el pueblo no quiere, y se les pudrió en el almacén. Ahora, con el mismo mecanismo de las notas del acto I (la línea de estado al pasar el ratón):

- **Almacén y tablón de pedidos** dicen la etapa, la Confianza («los pueblos la gastan en los tablones de la Compañía»), cada mercancía que quiere ahora con lo que falta para llenar la reserva, cuánto le queda para la siguiente etapa («Stage 3 after 600 Stone brick used: 247 so far») y qué no quiere todavía y desde qué etapa, con el aviso de que eso espera en el almacén y que el pan y las conservas se echan a perder allí. Diodo verde si la reserva está llena, amarillo si falta algo, rojo si está vacía.
- **No se rechaza nada**: el almacén es un cofre y no admite filtros. En cambio, la primera vez que aparece en un almacén una mercancía de una etapa posterior, una nota en el chat lo dice («Grindle Row doesn't want Bread yet (from stage 3). It waits in the goods shed and goes stale there.»).
- **Al llegar a la etapa 2** una nota dice que ahora quiere ladrillos y que el pan y las conservas llegan en la etapa 3, tras 600 ladrillos. La patente de la panadería y la frase xBk de la radio dicen lo mismo.
- La ventana de metas del acto II ([prototipo.md](prototipo.md)) enseña lo mismo mientras lleva al jugador de un pueblo a otro.

Código: `scripts/act2/village.lua`; textos: `locale/*/act2.cfg`, sección `[toc-village]`.

<img src="../art/screens/act2-guide/grindle-bricks-goal.png" width="600" alt="Grindle Row pide ladrillos">

_Etapa 2 de Grindle Row: la ventana de metas dice que quiere ladrillos y lo que falta en el almacén; Morwen pregunta cómo llamar a la calle nueva (v0.9.7)_

### Tras la cuarta ronda (apuesta, 17 dic 2026, Claude, v0.9.8)

- **Lo que le falta, al momento:** el almacén y el tablón de pedidos se vuelven a leer al meter o sacar mercancía (también con Ctrl+clic), al cerrar el almacén y al pasar el ratón por encima; antes, hasta el segundo siguiente, y los dos jugadores vieron «900 short» justo después de llenarlo.
- **Almacén vacío:** si el almacén de un pueblo lleva 5 min sin una mercancía que ya recibía (que ha usado alguna vez), una nota en el chat lo dice una vez, con una alerta en el almacén, hasta que vuelva a haber («Grindle Row's goods shed has had no Coal for 5 minutes.»). Ajuste «Reminders» ([prototipo.md](prototipo.md)).
- **El tren como camino:** la primera meta del acto II dice que los pueblos quedan lejos y que una línea de tren desde el lado de Ermita hasta sus apeaderos es la manera de abastecerlos, por la vieja explanación marcada en el mapa. A pie, los dos jugadores acabaron acarreando miles de unidades 1.500 casillas en cada sentido.
- **El tablón de obras en el mapa:** cuando los pueblos tienen la Confianza del puente de Emsbach, el tablón se marca en el mapa hasta que el puente está rehecho. El veterano oyó «el tablón de la Compañía junto al canal» y no había nada en el mapa.

### Tras la quinta ronda: el tren cuenta (apuesta, 17 dic 2026, Claude, v0.9.9)

Los dos jugadores a ciegas abastecieron todo a pie, y el veterano, que quería trenes, acabó el acto II sin necesitar ninguno: acarrear miles de unidades andando le salía siempre más barato que tender vía. Mecánica:

- **El consumo crece con la etapa.** Las etapas 1 y 2 siguen a pie; la 3 pide a pie casi la mochila llena cada media hora:

| Etapa | Carbón/min | Ladrillo/min | Pan/min | Conservas/min | Reserva del tablón (30 min) |
| --- | --- | --- | --- | --- | --- |
| 1 | 30 | — | — | — | 900 de carbón |
| 2 | 30 | 20 | — | — | 900 y 600 |
| 3 | 90 | 60 | 20 | 10 | 2.700, 1.800, 600 y 300 |

  Por hora en la etapa 3: 5.400 de carbón (108 huecos de inventario), 3.600 ladrillos (36), 1.200 panes y 600 latas, por pueblo. Confianza por unidad sin cambios (1, 2, 4 y 6; Low Kessick paga doble las conservas). Crecer de etapa sigue pidiendo 600 de carbón (1→2) y 600 ladrillos (2→3).

  Se puede seguir a pie: la reserva de 30 min de carbón y ladrillo son 72 de los 80 huecos del inventario (con pan y conservas, 90: dos viajes), y un almacén corto no quita Confianza, solo deja de darla. El tren no es obligatorio para abastecer; es lo cómodo y paga más. Lo que sí lo pide es la meta del tren, para cerrar el acto II.
- **Apeaderos.** Una parada de tren del jugador a menos de **30 casillas** del cartel del apeadero de un pueblo (Grindle Row (690, −44), Low Kessick (1060, 740)) es su apeadero; no hace falta ponerle nombre. Un tren parado allí (con locomotora y velocidad 0, sus vagones de carga a menos de 24 casillas de la parada, en manual o con horario) que **ha cargado en otra parada** lo descargan los vecinos en el almacén: lo que el pueblo quiere en su etapa, hasta **200 de cada mercancía por segundo y vagón**, mientras quepa. Lo que el jugador saca luego del almacén deja de contar como llegado en tren.
- **Solo trenes que vienen de otra parada** (apuesta, 18 dic 2026, Claude, tras la séptima ronda de partidas a ciegas; `watch_trains` en `scripts/act2/village.lua`): un tren se descarga en el apeadero de un pueblo si, desde la última vez que estuvo parado en ese apeadero, ha estado parado en **otra parada de tren** que no sea un apeadero del mismo pueblo (la de su horario, solo cuando la parada lo retiene: esperar ante una señal junto a una parada no cuenta; o, si va en manual, la que tenga a menos de 12 casillas de un extremo). Al salir del apeadero vuelve a necesitar otra parada. Cuenta cualquier línea honrada, también un lazo corto junto al pueblo; un vagón aparcado en el apeadero y llenado a mano no, porque nunca ha parado en otra. Queda un resquicio: llenar a mano un tren en una parada cercana que no sea el apeadero; pide al menos una línea con dos paradas. Sustituye a la regla de v0.9.9 (ver «Descartado»).
- **Lo que dice el apeadero** (apuesta, 18 dic 2026, Claude, misma ronda: el veterano no supo por qué no se descargaba su tren): cada parada a menos de 60 casillas (`HALT_ZONE`) de un cartel dice al pasar el ratón si es el apeadero o a cuántas casillas está del cartel; con Alt lleva en la propia parada un visto verde pequeño si es el apeadero o una cruz roja si no (desde v0.14.5; antes lo decía en letras encima, ver [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)). Un tren parado en el apeadero que no se descarga lo dice una vez por visita (texto flotante y nota): no ha pasado por otra parada, el almacén está lleno de lo que trae, o no trae nada de lo que el pueblo quiere ahora. Mientras descarga, un texto flotante dice cuánto cada segundo. El círculo de 30 casillas alrededor del cartel se dibuja al abrirse la meta del tren o al poner una parada cerca de un cartel: en el mapa, siempre; en el suelo, solo mientras el jugador señala el letrero del apeadero o una parada a menos de 60 casillas, o lleva una parada en la mano (tercera pasada de v0.14.5, apuesta, 19 dic 2026, Claude: siempre en el suelo parecía depuración).
- **Más Confianza por tren:** lo que llega en tren da **la mitad más de Confianza** (×1,5) cuando el pueblo lo usa; las fracciones se acumulan de un segundo a otro.
- **Primer tren:** el primer tren descargado en un apeadero lo dice una nota («The first train at Grindle Row's Halt: the villagers unloaded 1230 goods…») y Morwen (xR1, [radio-guion.md](radio-guion.md)). Desde v0.9.10 la nota sale al acabar de descargar ese tren, con el total y lo que el pueblo quería y se quedó en los vagones; antes contaba solo el primer segundo (200 de un tren de 1.000 en la sexta ronda, aunque los 1.000 entraron en el almacén).
- **Meta del tren** (6 de 9 en la ventana de metas): descargar **500 mercancías** en un apeadero, con flecha al apeadero de Grindle Row y marcas del carbón y la piedra de Cwm Doran: una línea corta desde las menas del valle, no las 1.700 casillas desde Ermita. Desde v0.9.10 dice que las paradas llegan con Automated rail transportation (en su lista de investigaciones), que una va a menos de 30 casillas del cartel y otra donde cargue el tren, y que pasar el ratón por una parada dice si cuenta.
- **Esperas de las etapas 1 y 2** (apuesta, 18 dic 2026, Claude, tras la sexta ronda: «a wait gate»): las metas de carbón y ladrillos dicen cuántos minutos faltan a su ritmo con el almacén surtido y qué hacer mientras (con el carbón, la investigación de las paradas y una línea desde el carbón de Cwm Doran; con los ladrillos, el pozo Maestro y Hollow Cross). Las cifras no cambian.
- **Piedra de Low Kessick:** al llegar a su etapa 2, una nota dice dónde está la piedra más cercana (Samar, (930, 990)), con distancia, dirección y coordenadas desde v0.9.10 (el enlace del mapa solo salía vacío donde no se dibuja), y las metas la marcan en el mapa mientras siga en esa etapa.

Código: `scripts/act2/village.lua` (`STAGES[3].rates`, `HALT_R`, `UNLOAD_S`, `RAIL_BONUS`, `RAIL_GOAL`, `HALT_ZONE`, `watch_trains`); pruebas en `e2e_act2` (tablón de la etapa 3; el lazo de la séptima ronda junto a Grindle Row, con «Doran pickup» y «Grindle Row Halt» en (681, −49): el tren dejado a mano en el apeadero no se descarga y dice por qué, las paradas dicen si cuentan, el círculo sale, y el tren con horario que carga en «Doran pickup» se descarga entero; Confianza ×1,5). Cifras para ajustar al jugar.

| <img src="../art/screens/polish7/halt-ring.png" width="300" alt="Anillo del apeadero"> | <img src="../art/screens/polish7/halt-stops.png" width="300" alt="Dos paradas"> | <img src="../art/screens/act2-close/halt-train.png" width="300" alt="Tren en Grindle Row Halt"> |
|---|---|---|
| _El círculo de 30 casillas del apeadero dibujado en el suelo, con un tren en un lazo (v0.9.10)_ | _Dos paradas: la de fuera del círculo dice a cuántas casillas está; la de dentro, que es el apeadero (v0.9.10)_ | _Un tren parado en Grindle Row Halt; Morwen lo comenta (v0.9.9)_ |

### Tras la octava ronda: etapa 3 más suave, Confianza más cara, oficina de dibujo (apuesta, 18 dic 2026, Claude, v0.10.1)

Un veterano acabó los actos I y II en 3:33 con 14.000 de Confianza; el puente de 1.500 le pareció regalado, el salto de 30 a 90 de carbón de la etapa 3 le pilló sin línea suficiente, y para investigar las patentes de los pueblos hizo viajes de 2.000 casillas a sus laboratorios.

- **Etapa 3: 60 de carbón y 40 ladrillos por minuto** (eran 90 y 60; pan 20 y conservas 10 igual). Reserva del tablón: 1.800, 1.200, 600 y 300. A pie, 66 de los 80 huecos cada media hora: el tren sigue siendo lo cómodo. Sustituye la fila de la etapa 3 de la tabla de arriba.
- **Lo que gastará la etapa siguiente se dice antes:** el almacén y el tablón, al pasar el ratón, añaden a «Stage 3 after 600 Stone brick used» lo que la etapa 3 gasta por minuto, mercancía a mercancía.
- **La etapa 3 paga la mitad por unidad:** 0,5 de Confianza por carbón, 1 por ladrillo, 2 por pan y 3 por lata (Low Kessick, 6 por lata). Las fracciones se guardan de un segundo a otro (`trust_frac`; también las del tren). Un pueblo surtido en la etapa 3 da unos 140 por minuto a pie (210 en tren), unas dos veces lo de la etapa 2, no siete. Las etapas 1 y 2 pagan igual que antes (1 y 2), así que dos pueblos bien surtidos llegan a la etapa 3 con unos 5.400.
- **El puente de Emsbach cuesta 4.000** (era 1.500): con dos pueblos en la etapa 3 está al alcance; con uno solo, unos diez minutos más de etapa 3. Lo que sobra queda para las obras de los actos III y IV (calzada de Thornfell, calzada de Number One a 2.500, que en v0.12.0 pasa a 6.000; [acto3.md](acto3.md), [acto4.md](acto4.md)), cuyos precios hay que revisar con estas cifras. La Confianza sigue sin cambiarse por objetos (decisión de Jorge). Una partida vieja que aún no había pedido el puente necesita ahora 4.000.
- **Oficina de dibujo:** al llegar a la etapa 2, cada pueblo presta su vieja oficina de dibujo, junto al almacén: un laboratorio que no necesita corriente (no se puede desmontar). Sirve para investigar allí la patente que ha encontrado el pueblo con los paquetes de ciencia que lleve el jugador, sin volver a la base. Las patentes (panadería y conservera) bajan a 50 unidades de 15 s: con la oficina sola, 12,5 minutos. Una nota lo dice al llegar a la etapa 2, y las metas de ladrillos y de Low Kessick lo nombran. Una partida que ya estaba en la etapa 2 la recibe al cargar. Encaja en la historia: la Compañía dibujaba sus patentes en cada pueblo; los vecinos guardaron la oficina. Descartado: dar los paquetes de ciencia a cambio de Confianza (la Confianza no se cambia por objetos).

Código: `scripts/act2/village.lua` (`STAGES[3].rates`, `STAGES[3].trust`, `V.place_office`, `V.rates_text`), `layout-act2.lua` (`south.bridge.cost`), `data-act2.lua` (`toc-drawing-office`, coste de las patentes).

### Etapa 4 y los pueblos de la costa (apuesta, 18 dic 2026, Claude, v0.11.0)

- **Etapa 4 (piezas):** cuando se abre la costa (acto III), un pueblo en la etapa 3 crece tras usar 600 panes y pide, además de lo de la etapa 3, engranajes 20/min (1 de Confianza) y motores 2/min (10). Antes, su almacén dice que la etapa 3 es la última hasta que llegue la línea. Los pueblos del acto II no tienen cuarta fila de casas.
- **Etapa 4 con las cifras de la octava ronda (apuesta, 18 dic 2026, Claude, al juntar `polish8` con `act3`):** la etapa 4 gasta lo mismo que la etapa 3 de carbón y ladrillo (60 y 40, no 90 y 60) y paga por ellos, el pan y las conservas la Confianza de la etapa 3 (la mitad); engranajes y motores pagan lo suyo (1 y 10).
- **Marrow Bank** (1585, 832), junto al viaducto del lado de Emsbach: lleva las cuentas. La Confianza que gana se apunta y la paga cada 20 min con un 10 % más (señal `B` del tablón: lo apuntado).
- **Saint Orrin** (2050, 1075), el puerto: la flota entra cada 40 min (la primera, 30 min después de abrirse el acto) y en sus 10 min en puerto el pueblo gasta el triple de todo (señal `F`: minutos hasta que entre; 0 en puerto).
- Antes de abrirse la costa los dos están construidos y dormidos: el tablón dice «Waiting for the line» y no gastan nada. Detalle en [acto3.md](acto3.md#la-entrada-en-el-juego-v0110).

### Tras la novena ronda: Ebbwater y la calzada (apuesta, 19 dic 2026, Claude, v0.11.3)

Un veterano llegó a la costa con 4.815 de Confianza y tenía 8.100 poco después; la calzada de Thornfell (1.000) no le costó nada. Y Ebbwater, desde la etapa 3, quemaba el triple de combustible sólido y lo pagaba entero, cuando los demás pueblos, tras la octava ronda, gastan el doble de carbón en la etapa 3 y lo pagan a la mitad.

- **Ebbwater sigue la regla del carbón:** su combustible sólido es su carbón, así que desde la etapa 3 pide el doble (20/min, eran 30) y paga la mitad por unidad (1,5 de Confianza, eran 3), igual en la etapa 4. Las etapas 1 y 2 no cambian (10/min, 3 cada uno).
- **La calzada de Thornfell cuesta 6.000** (era 1.000): más que el puente de Emsbach (4.000), porque llega con los pueblos de la costa pagando; con Marrow Bank pagando sus cuentas y Saint Orrin y su flota, unos 20–30 min de costa. Una partida vieja que aún no la había pedido necesita ahora 6.000. La calzada de Number One quedaba por revisar con el acto IV: en v0.12.0 pasó de 2.500 a 6.000, lo mismo que Thornfell ([acto4.md](acto4.md#obra-de-confianza-la-calzada-de-number-one)); se deja así al juntar las dos ramas (v0.12.1).

Código: `scripts/act2/village.lua` (`STAGES[3].trust` y `STAGES[4].trust` con `solid-fuel`, `stage_of`), `layout-act3.lua` (`thornfell_causeway.cost`).

### Letreros (apuesta, 19 dic 2026, Claude, v0.14.5)

- El nombre del pueblo, el de su apeadero y su almacén («Goods shed») van en letreros de la Compañía, y el del pueblo sale en el mapa. El almacén dice al pasar el ratón cuánto tiene y qué pide; la etapa y la Confianza están ahí y en las metas (antes, también en letras sobre el pueblo: «Stage 3 · 4.709 Confianza», «Waiting for the line»). «Drawing office» ya no está escrito: la oficina lo dice al pasar el ratón. El visto o la cruz de una parada va en la propia parada, del tamaño de los iconos del juego. Ver [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145).
- El tablón de obras (puentes y calzadas) dice al pasar el ratón qué obra es y cuánta Confianza pide; junto a él, una chapa con el nombre de la obra. Que está rota lo dice al pasar el ratón («Thornfell Causeway: broken», luego «rebuilt») y se ve en el hueco (tercera pasada: antes «(broken)» en el letrero).
- El turno que pide el pozo Maestro lo dice su pizarra al pasar el ratón («Day shift: 50 coal …»), y con Alt lleva encima los iconos de lo que pide, como el juego marca lo que hace una máquina; al despertar se quitan. La jaula y el torno ya no tienen letrero: se nombran al pasar el ratón (tercera pasada; antes, un letrero junto a la pizarra con el turno, y otro en la jaula y el torno).

| <img src="../art/screens/maptext/a3-grindle-village-before.jpg" width="440" alt="Grindle Row con letras en el aire"> | <img src="../art/screens/maptext/a3-grindle-village-after.jpg" width="440" alt="Grindle Row con sus letreros"> |
|---|---|
| _Grindle Row en 0.14.0: el nombre, la etapa y lo que pide, en letras en el aire (960×600)_ | _El mismo pueblo con sus letreros de la Compañía, cuarta pasada (1920×1080, zoom 1, con Alt, v0.14.5)_ |
| <img src="../art/screens/signs-review/village-windows-before.png" width="440" alt="Ventanas como cuadrados naranjas"> | <img src="../art/screens/signs-review/village-windows-after.png" width="440" alt="Ventanas con el brillo de las lámparas"> |
| _Las ventanas de las casas, un cuadrado naranja plano (`c68a1c0`)_ | _El brillo redondo del cristal de las lámparas, también en partidas viejas al actualizar (revisión de v0.14.5)_ |

### La decisión del horno (apuesta, 19 dic 2026, Claude, v0.12.2)

Lo que hace a los pueblos la decisión del acto IV ([acto4.md](acto4.md#la-decisión-en-el-juego-v0122), [epilogo.md](epilogo.md)):

- **Finish the work:** los pueblos se quedan en su etapa (`storage.villages_frozen`). Siguen pidiendo mercancías y dando Confianza, y el tablón de obras sigue abierto, pero ya no crecen aunque gasten de sobra. El almacén lo dice: «It stays at stage N: the furnace's steel went to the work upstairs. It still asks for goods and pays Trust.».
- **Give it to the villages:** cada pueblo con gente sube una etapa al momento, con su fila de casas y su nota, como si hubiera crecido. El que ya está en la etapa 4 recibe 500 de Confianza. Un pueblo vacío (Thornfell antes de rehacer su calzada) se queda como está. Después siguen creciendo con normalidad.

### Las cuentas de Marrow Bank cuentan para las obras (apuesta, 19 dic 2026, Claude, v0.14.1)

En la décima ronda la Confianza se quedó en 5.999 de 6.000 cuatro minutos con la calzada de Number One por pedir: lo que faltaba estaba apuntado en las cuentas de Marrow Bank, que aún no las había pagado. No era redondeo (la Confianza siempre es un número entero). Desde v0.14.1:

- El tablón de obras enseña junto al precio lo apuntado en las cuentas («and N in Marrow Bank's books, settled when you ask»), y el botón se puede pulsar si la Confianza más lo apuntado llega al precio; la chincheta del tablón sale con la misma cuenta.
- Al pedir la obra con lo apuntado, las cuentas se saldan en ese momento, enteras y **sin** el 10 % de más (`village.settle_books`), con una nota en el chat; lo que sobra queda como Confianza. Si la Confianza sola llega, las cuentas no se tocan y siguen pagando a su hora con su 10 %.
- Prueba: `e2e_act3` pide la calzada de Thornfell con 5.990 de Confianza y 15,4 apuntados (quedan 5 de Confianza y 0,4 apuntado).

Código: `scripts/act2/village.lua` (`books_owed`, `settle_books`), `scripts/act2/works.lua` (`open`, `ask`, `pin_boards`).

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** manías de Saint Orrin, Marrow Bank, Ebbwater y Thornfell, etapa 4 (engranajes y motores) y calzada de Thornfell en [acto3.md](acto3.md#pueblos); calzada de Number One (2.500; 6.000 desde v0.12.0, apuesta del 19 dic 2026) en [acto4.md](acto4.md#obra-de-confianza-la-calzada-de-number-one); un pueblo en la etapa 4 que «sube» recibe 500 de Confianza.

- La manía de Saint Orrin, Marrow Bank y Ebbwater.
- Ajustar consumo por minuto y Confianza por etapa al jugar.
- Obras de Confianza de los actos III y IV (muelle de Saint Orrin, puentes de la costa).

## Fuentes

Wiki de Factorio (caducidad), Friday Facts #414, Transport Fever 2, Anno 1800, Project Cybersyn y Colony Builder: en la sección Investigación del boceto.
