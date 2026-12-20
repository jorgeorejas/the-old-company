# Epílogo orbital y los dos finales

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»):** todas las apuestas del boceto, incluido que Morwen está en la estación.

- Resumen original: [The Old Company: decisiones del epílogo orbital](https://claude.ai/artifact/FK6Pjh57ENzoYKkJQxePqz)
- Boceto con los dos finales recorribles: [The Old Company: boceto del epílogo orbital](https://claude.ai/artifact/8NymtoHY4zHNEy8uJkvnER) (preguntas `orb-*`)

El epílogo dura unas 4 horas (de la 32 a la 36). Restauras Upcast Station, la estación abandonada de la Compañía, que es una ruina más pero en órbita, y viajas a Nauvis. Los dos finales del horno alto llegan a la órbita por caminos distintos.

## Decisiones

| Pregunta | Decidido |
| --- | --- |
| Nombre de la estación | **Upcast Station** (el upcast shaft es el pozo por el que sale el aire de la mina) |
| Diferencia entre finales | «Finish the work» completa la estación según el plano de la Compañía; «Give it to the villages» la desmonta para los pueblos y viajas en un casco propio |
| La estación como ruina | El centro de mando funciona y lo demás está en gris; un solo hueco, la planta de oxidante, sin la que los propulsores no arrancan; planos prohibidos mientras sea ruina |
| Dónde está Morwen | En Upcast: el relé 7 es la estación. Al subir la encuentras (amplía el giro de la radio) |
| Asteroides | Ruta corta Valle–Nauvis con rocas pequeñas y medianas; las torretas de la estación («rock-breakers») las rompen; nada vivo a lo que disparar |
| Precio de terminar la obra | Los pueblos se quedan en su etapa: siguen pidiendo, ya no crecen |
| Cómo se sube | Restaurando la vieja plataforma de lanzamiento junto al horno, última ruina del acto IV |
| Llegada a Nauvis | Pantalla de victoria con tus cifras y opción de seguir; último mensaje de Morwen según final y respuestas; placa «First ship to Nauvis»; sin créditos |
| Después | El Valle sigue siendo el planeta de origen, con pueblos y récords activos; la radio calla salvo 3 postales; Upcast es tu primera plataforma de Space Age |

## Los dos finales

| | Finish the work | Give it to the villages |
| --- | --- | --- |
| El horno alto | Arde a plena marcha; su acero completa la estación | Se apaga y se desmonta; cada pueblo sube una etapa |
| Los pueblos | Se quedan en su etapa | Suben una etapa con el horno y otra con las cápsulas de las alas |
| La estación | Rellenas el plano de la Compañía (~1.100 baldosas), sin planos propios | Desmontas las alas a medio hacer y las bajas en cápsulas; al núcleo le añades tu casco, con planos libres |
| Morwen | Se queda a bordo: «Someone should keep the books.» | Baja en la última cápsula: «Tell Saint Orrin to put the kettle on.» |
| Te llevas | Una estación grande | Un casco pequeño diseñado por ti |

## Los 7 pasos

1. **32:00, el horno alto.** Se decide el final.
2. **32:30, la vieja plataforma de lanzamiento.** Un cohete sube al ingeniero y la primera carga.
3. **33:00, a bordo de Upcast.** Todo gris salvo el centro de mando. Morwen, en persona: «I told you I wasn't a recording. I never told you where I was.»
4. **33:30, los propulsores muertos.** Falta la planta de oxidante: el acertijo que enseña las plataformas sin tutorial.
5. **34:30, la obra o el reparto.**
6. **35:30, salida hacia Nauvis.** Se programa como un horario de tren; las rock-breakers limpian la ruta.
7. **36:00, órbita de Nauvis.** Victoria, último mensaje y placa. Se sigue jugando Space Age normal.

Los pasos 2, 3, 4 y 6 son iguales en los dos finales. Mensajes: E1–E9 y postales P1–P3 en [radio-guion.md](radio-guion.md).

**Apuesta (19 dic 2026, Claude, v0.14.1, tras la décima ronda):** con «Finish the work», el acero del horno sube a la estación de verdad: la vieja plataforma manda el cimiento del plano en cohetes de la Compañía mientras el jugador está arriba, y la tabla de arriba se lee así («su acero completa la estación»). El jugador sube los paneles y las torretas, y las metas se lo dicen antes de subir. Se puede bajar al Valle y volver: [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141).

## En el juego

Capturas de la partida de prueba con «Finish the work» (arnés de [herramientas.md](herramientas.md)); lo que hay en el juego y cómo se hizo está en [epilogo-impl.md](epilogo-impl.md).

| <img src="../art/screens/act4-0.13.0/upcast.png" width="300" alt="Upcast Station en órbita"> | <img src="../art/screens/act4-0.13.0/upcast-radio.png" width="300" alt="Morwen en Upcast"> | <img src="../art/screens/act4-0.13.1/upcast-drawing-done.png" width="300" alt="El plano de la Compañía terminado"> |
|---|---|---|
| _Upcast Station dormida sobre el Valle: el centro de mando, los paneles, los propulsores y, marcado, el hueco de la planta de oxidante (v0.13.0)_ | _Paso 3, a bordo: E3 en directo desde Upcast, «I told you I wasn't a recording. I never told you where I was.» (v0.13.0)_ | _Paso 5, el plano de la Compañía terminado: metas del acto IV en 12 de 14, falta fijar el rumbo a Nauvis; Morwen pregunta si quieres saber por qué se quedó (v0.13.1)_ |

| <img src="../art/screens/act4-0.13.1/victory-screen.png" width="400" alt="Pantalla de victoria"> | <img src="../art/screens/act4-0.13.1/radio-postcard.png" width="400" alt="Primera postal de Morwen"> |
|---|---|
| _Paso 7, en órbita de Nauvis: «First ship to Nauvis» con las cifras de la partida (2:25, 14 de 14 ruinas, 1 de 30 récords) y «Continue» para seguir jugando (v0.13.1)_ | _Después: una postal de Morwen en la radio, con su dibujo de la estación: «Another planet. I've written it in the ledger under "assets".» (v0.13.1)_ |

| <img src="../art/screens/polish10/upcast-goal-way-down.png" width="400" alt="La meta del plano con el camino de bajada"> | <img src="../art/screens/polish10/drop-lands-by-pad.png" width="400" alt="Recién bajado junto a la vieja plataforma"> |
|---|---|
| _Bajar y volver con «Finish the work»: la meta del plano dice que se baja con «Descender a un planeta» y que la vieja plataforma guarda un cohete para volver a subir (v0.14.1)_ | _La cápsula del jugador baja junto a la vieja plataforma, no entre árboles a 250 casillas (v0.14.1)_ |

## Descartado

- Un mismo epílogo para los dos finales; que solo un final llegue a la órbita.
- Asteroides grandes (obliga a combatir) o ruta sin asteroides (no enseña nada).
- Que los pueblos pierdan una etapa al terminar la obra.
- Subir con un silo de cohetes normal.
- Créditos finales con los vecinos.

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** cómo se construye, plano de Upcast, hueco del oxidante y finales: [epilogo-impl.md](epilogo-impl.md); la vieja plataforma de lanzamiento: [acto4.md](acto4.md#última-ruina-la-vieja-plataforma-de-lanzamiento).

- Plano de Upcast: núcleo, alas, proa y dónde va el hueco.
- La plataforma de lanzamiento como ruina del acto IV.
- API 2.x: crear la plataforma por script con entidades averiadas, asteroides de la ruta, `set_game_state` con `can_continue`.
- Better Victory Screen (opcional) para la pantalla final ([mods.md](mods.md)).
- **No implementado** en el prototipo.
