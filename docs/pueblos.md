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

## En el prototipo (acto II, apuestas)

Grindle Row está construido en Cwm Doran (centro en (690, 8) tras el traslado a Nauvis): almacén abierto 6×2 y tablón de pedidos (combinador constante con lo que falta). **Apuestas sin confirmar:** carbón 30/min; etapa 2 tras 600 de carbón (ladrillo 20/min, calle nueva cuyo nombre sale de la pregunta 2 de la radio); Confianza 1 por carbón y 2 por ladrillo, todavía no se gasta en nada. Ver [prototipo.md](prototipo.md).

### Gasto de la Confianza

**Decidido (16 dic 2026, Jorge en tarjeta):** tablón de obras con botón. Junto a cada obra grande rota de la Compañía hay un tablón; al acercarte, una ventana dice la obra, su precio en Confianza y cuánta tienen los pueblos. «Ask the villages» la gasta y una cuadrilla la rehace en un minuto. La primera obra es el puente de Emsbach (1.500, apuesta). Descartado: obra automática al llegar al precio, y Confianza como peaje para despertar ruinas.

### Low Kessick y la etapa 3 (apuestas)

Low Kessick (Samar) es el segundo pueblo: mismo almacén y tablón, 3 filas de casas, abre la patente de la conservera en la etapa 2. Manías propuestas: Low Kessick deja luz en todas las ventanas y paga doble por las conservas; Grindle Row quiere el pan fresco (media Confianza por debajo del 75 %). Etapa 3 = pan (10/min, 4 de Confianza) y conservas (5/min, 6); desde v0.9.9 la etapa 3 gasta más (ver «Tras la quinta ronda»). Detalle y recetas en [prototipo.md](prototipo.md).

### Lo que el pueblo dice que quiere (apuesta, 17 dic 2026, Claude, v0.9.7)

Tras la tercera ronda de partidas a ciegas: los dos jugadores llegaron a Grindle Row y no supieron qué quería (dieron con el carbón probando), cuándo crecería ni para qué servía la Confianza; los dos hornearon pan en la etapa 2, que el pueblo no quiere, y se les pudrió en el almacén. Ahora, con el mismo mecanismo de las notas del acto I (la línea de estado al pasar el ratón):

- **Almacén y tablón de pedidos** dicen la etapa, la Confianza («los pueblos la gastan en los tablones de la Compañía»), cada mercancía que quiere ahora con lo que falta para llenar la reserva, cuánto le queda para la siguiente etapa («Stage 3 after 600 Stone brick used: 247 so far») y qué no quiere todavía y desde qué etapa, con el aviso de que eso espera en el almacén y que el pan y las conservas se echan a perder allí. Diodo verde si la reserva está llena, amarillo si falta algo, rojo si está vacía.
- **No se rechaza nada**: el almacén es un cofre y no admite filtros. En cambio, la primera vez que aparece en un almacén una mercancía de una etapa posterior, una nota en el chat lo dice («Grindle Row doesn't want Bread yet (from stage 3). It waits in the goods shed and goes stale there.»).
- **Al llegar a la etapa 2** una nota dice que ahora quiere ladrillos y que el pan y las conservas llegan en la etapa 3, tras 600 ladrillos. La patente de la panadería y la frase xBk de la radio dicen lo mismo.
- La ventana de metas del acto II ([prototipo.md](prototipo.md)) enseña lo mismo mientras lleva al jugador de un pueblo a otro.

Código: `scripts/act2/village.lua`; textos: `locale/*/act2.cfg`, sección `[toc-village]`.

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
- **Apeaderos.** Una parada de tren del jugador a menos de **30 casillas** del cartel del apeadero de un pueblo (Grindle Row (690, −44), Low Kessick (1060, 740)) es su apeadero; no hace falta ponerle nombre. Un tren parado allí (con locomotora y velocidad 0, sus vagones de carga a menos de 24 casillas de la parada, en manual o con horario) que **viene de lejos** lo descargan los vecinos en el almacén: lo que el pueblo quiere en su etapa, hasta **200 de cada mercancía por segundo y vagón**, mientras quepa. Lo que el jugador saca luego del almacén deja de contar como llegado en tren.
- **Solo trenes que vienen de lejos** (apuesta, 17 dic 2026, Claude, en la revisión de v0.9.9): un tren cuenta como llegado de lejos cuando se le ha visto a 100 casillas o más del cartel del apeadero, y deja de contar al salir otra vez de la zona del apeadero (60 casillas). Sin esto, un vagón aparcado en el apeadero y llenado a mano daba la Confianza del tren por lo acarreado a pie y cumplía la meta del tren sin línea. Queda un resquicio pequeño: lo que se mete a mano en un tren que acaba de llegar, mientras sigue parado, también se descarga. Cada vuelta pide un viaje de verdad. El carbón y la piedra de Cwm Doran están a unas 230 a 270 casillas de Grindle Row; la piedra de Samar, a unas 280 de Low Kessick. Código: `HALT_FROM` y `HALT_ZONE` en `scripts/act2/village.lua`.
- **Más Confianza por tren:** lo que llega en tren da **la mitad más de Confianza** (×1,5) cuando el pueblo lo usa; las fracciones se acumulan de un segundo a otro.
- **Primer tren:** el primer tren descargado en un apeadero lo dice una nota («The first train at Grindle Row's Halt: the villagers unloaded 400 goods…») y Morwen (xR1, [radio-guion.md](radio-guion.md)).
- **Meta del tren** (6 de 9 en la ventana de metas): descargar **500 mercancías** en un apeadero, con flecha al apeadero de Grindle Row y marcas del carbón y la piedra de Cwm Doran: una línea corta desde las menas del valle, no las 1.700 casillas desde Ermita.
- **Piedra de Low Kessick:** al llegar a su etapa 2, una nota dice dónde está la piedra más cercana (Samar, (930, 990)) y las metas la marcan en el mapa mientras siga en esa etapa.

Código: `scripts/act2/village.lua` (`STAGES[3].rates`, `HALT_R`, `UNLOAD_S`, `RAIL_BONUS`, `RAIL_GOAL`, `HALT_FROM`, `HALT_ZONE`); pruebas en `e2e_act2` (tablón de la etapa 3, vagón aparcado sin descargar, tren en el apeadero de Grindle Row, Confianza ×1,5). Cifras para ajustar al jugar.

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** manías de Saint Orrin, Marrow Bank, Ebbwater y Thornfell, etapa 4 (engranajes y motores) y calzada de Thornfell en [acto3.md](acto3.md#pueblos); calzada de Number One (2.500) en [acto4.md](acto4.md#obra-de-confianza-la-calzada-de-number-one); un pueblo en la etapa 4 que «sube» recibe 500 de Confianza.

- La manía de Saint Orrin, Marrow Bank y Ebbwater.
- Ajustar consumo por minuto y Confianza por etapa al jugar.
- Obras de Confianza de los actos III y IV (muelle de Saint Orrin, puentes de la costa).

## Fuentes

Wiki de Factorio (caducidad), Friday Facts #414, Transport Fever 2, Anno 1800, Project Cybersyn y Colony Builder: en la sección Investigación del boceto.
