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

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** manías de Saint Orrin, Marrow Bank, Ebbwater y Thornfell, etapa 4 (engranajes y motores) y calzada de Thornfell en [acto3.md](acto3.md#pueblos); calzada de Number One (2.500) en [acto4.md](acto4.md#obra-de-confianza-la-calzada-de-number-one); un pueblo en la etapa 4 que «sube» recibe 500 de Confianza.

- La manía de Saint Orrin, Marrow Bank y Ebbwater.
- Ajustar consumo por minuto y Confianza por etapa al jugar.
- Obras de Confianza de los actos III y IV (muelle de Saint Orrin, puentes de la costa).

## Fuentes

Wiki de Factorio (caducidad), Friday Facts #414, Transport Fever 2, Anno 1800, Project Cybersyn y Colony Builder: en la sección Investigación del boceto.
