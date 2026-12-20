# La radio

**Decidido (15 dic 2026, Jorge dentro del boceto):** las 10 respuestas coinciden con las apuestas. **Guion completo aprobado** el mismo día en el chat («lo veo perfecto»), con tres cambios: ver [radio-guion.md](radio-guion.md).

- Resumen original: [The Old Company: decisiones de la radio](https://claude.ai/artifact/TdCNota7DgDirMLNZC9JNx)
- Boceto con los mensajes 1–10: [The Old Company: boceto de la radio](https://claude.ai/artifact/Tvg8eb5ZJd5wtX54ySBPo4) (preguntas `radio-*`)
- Guion: [radio-guion.md](radio-guion.md) (copia de [radio script](https://claude.ai/artifact/9vzQh7JnQFQRevz4WEhbSP))

## Decisiones

| Tema | Decisión |
| --- | --- |
| Quién habla | Morwen Hale, técnica de la Compañía, emite desde el relé 7. El jugador es «the engineer» |
| Tono | Seco y cálido, con humor de mina; 2 a 5 frases; habla de gente, nunca de mecánicas |
| Idioma | Todo en inglés en el juego (con traducción al español en `locale/es-ES`) |
| Giro | Parecen grabaciones hasta el acto III; en el mensaje 28 el canal pasa a LIVE y ella cita tu respuesta a la pregunta 1 |
| Segundo giro | En el epílogo descubres dónde estaba: el relé 7 es Upcast Station ([epilogo.md](epilogo.md)) |
| Pistas | Disfrazadas de recuerdos: una a los 20 min de atasco y otra más clara a los 40 |
| Ventana | Pequeña, en una esquina, sin pausar la partida, con historial |
| Ritmo | Por hitos, nunca por tiempo; mínimo 10 min entre dos, los demás esperan en cola |
| Respuestas | 6 preguntas (mensajes 9, 21, 29, 37, 42 y E5) con dos respuestas cada una |
| Silencio | Callar cuenta como respuesta y ella lo nota; el final cambia si callaste en 4 o más |
| Sonido | Estática al abrir y un pitido corto al llegar; sin voces ni ambiente |
| Mensajes 1–10 | Aprobados tal como están en el boceto |
| Primer pueblo | Grindle Row (Cwm Doran); Saint Orrin es el puerto del acto III |

**Apuesta (17 dic 2026, Claude, tras dos partidas a ciegas de v0.9.5):** las pistas salen a los **10 y 20 min** de atasco, no a los 20 y 40 de la tabla: los dos jugadores lo dejaron unos 12 min después de que acabara la guía de inicio, sin haber oído ninguna. Cambia en todas las ruinas (`lib.watch` en `scripts/lib.lua`, `lib.HINT1_MINUTES` y `lib.HINT2_MINUTES`). En [radio-guion.md](radio-guion.md) los momentos siguen escritos como «20 min» y «40 min»: léase 10 y 20.

Nombres inventados del lore: relé 7, Tomos (el del lavadero), Saint Orrin.

## Descartado

- Claude escribiendo la radio en directo por RCON (decisión 3 del PRD).
- Tonos formal y melancólico.
- Ventana central que pausa; aviso solo con luz.
- Fondo de mina y sonido de teletipo.

## En el prototipo

- Botón con icono (`relay-radio.png`) en el `mod_gui` button flow, arriba a la izquierda, junto a Informatron. Jorge pidió que no fuera un botón de texto.
- Historial: botón «Historial» y clic derecho en el botón de radio; mensajes numerados por llegada con hora h:mm:ss.
- Textos en `locale/<idioma>/radio.cfg` (sección `[toc-radio]`), nunca en Lua.
- **Apuesta:** mensajes inventados fuera del guion para cosas que el guion no cubría: xL, xP (acto I) y xS2–xS4 (ruinas de señales 2–4, en `scripts/signals/radio.lua`). Jorge no los ha revisado; se quedan, con su español en castellano: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).
- En el escenario de pruebas la radio espera 1 min entre mensajes en vez de 10.
- **Apuesta (18 dic 2026, Claude, v0.10.1, tras la octava ronda de partidas a ciegas):** un sitio que Morwen nombra lleva una marca en el mapa (icono, sin texto) la primera vez: Hollow Cross (m19), Tallyman's Crossing (m18, xT1, xT2, xB), el pozo Maestro (m24, m25) y la costa, en el rótulo «To the coast» (m26). La marca se quita al despertar su ruina. Campo `pin` de cada mensaje (`scripts/radio-messages.lua`, `scripts/signals/radio.lua`); las marcas en `scripts/goals.lua` (`GO.PINS`). El veterano oyó esos nombres mucho antes de que una meta los marcara. Las preguntas abren la radio y lo dicen en el chat ([radio-guion.md](radio-guion.md)).

<img src="../art/docs/radio-antes-despues.png" width="560" alt="La radio arriba a la derecha con 0:00 y arriba a la izquierda con la hora de cada mensaje">

_La ventana de la radio con el historial abierto: arriba a la derecha y todos los mensajes a 0:00 (v0.5.9, histórico) frente a arriba a la izquierda con la hora de cada mensaje (v0.5.10)._

<table>
<tr>
<td><img src="../art/screens/jugable/radio-xP1.png" width="420" alt="Radio con la pista xP1 junto a la cápsula"><br><em>La radio en la partida, en español: pista xP1 de la casa de bombas junto a la cápsula, v0.9.4.</em></td>
<td><img src="../art/screens/act2-guide/grindle-coal-goal-radio.png" width="260" alt="Pregunta 1 de Morwen con dos botones"><br><em>Una pregunta de Morwen (la 1, Grindle Row) con sus dos respuestas como botones y «Or say nothing», v0.9.7.</em></td>
</tr>
</table>

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** disparadores exactos de m27–m43, E1–E9 y P1–P3 en [acto3.md](acto3.md#radio), [acto4.md](acto4.md#radio-del-acto-iv) y [epilogo-impl.md](epilogo-impl.md#radio-ids-y-cuándo-saltan); comentarios de récords atados a su placa en [records-impl.md](records-impl.md#6-radio). Mensajes nuevos fuera del guion: xW1, xW2, xW, xH1, xH2, xQ1, xQ2, xQ, xTh, xT1, xT2, xN1, xE2, xU1, xU2. El indicador pasa a «LIVE» con m28 y no vuelve atrás.

- Mensajes del epílogo con variantes por final (en el guion hay 9 más 3 postales; falta encajarlos con el plano de Upcast).
- Comentarios de Morwen a los récords (uno por acto) y la reacción a pueblos abandonados.

## Fuentes

Firewatch (GDC 2017 y 2019), Subnautica y Subnautica 2 (PC Gamer), Factorio (Wikipedia): en la sección Investigación del boceto.
