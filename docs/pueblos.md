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

Low Kessick (Samar) es el segundo pueblo: mismo almacén y tablón, 3 filas de casas, abre la patente de la conservera en la etapa 2. Manías propuestas: Low Kessick deja luz en todas las ventanas y paga doble por las conservas; Grindle Row quiere el pan fresco (media Confianza por debajo del 75 %). Etapa 3 = pan (10/min, 4 de Confianza) y conservas (5/min, 6). Detalle y recetas en [prototipo.md](prototipo.md).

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

## Pendiente

- La manía de Saint Orrin, Marrow Bank y Ebbwater.
- Ajustar consumo por minuto y Confianza por etapa al jugar.
- Obras de Confianza de los actos III y IV (muelle de Saint Orrin, puentes de la costa).

## Fuentes

Wiki de Factorio (caducidad), Friday Facts #414, Transport Fever 2, Anno 1800, Project Cybersyn y Colony Builder: en la sección Investigación del boceto.
