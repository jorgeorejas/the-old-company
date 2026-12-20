# Ruinas como acertijos

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»):** todas las apuestas del boceto.

- Resumen original: [Herencia: decisiones de las ruinas](https://claude.ai/artifact/21nguNR38jkMVotymmMwJt)
- Boceto jugable de la primera ruina: [Herencia: boceto de la primera ruina](https://claude.ai/artifact/9JCMBcxhQesRyDVWE5tKpY) (preguntas `ruina-*`)
- Investigación de la API para dormir máquinas: `investigacion/api-ruinas-dormidas.md` en los archivos del proyecto.

## La idea

Cada ruina es una línea de producción fantasma: máquinas en gris con huecos. El jugador mira qué entra y qué sale, deduce qué falta, lo fabrica y lo pone. Cuando la línea produce al ritmo correcto durante 60 s seguidos, la ruina despierta. Sin texto de ayuda; la única pista es la ruina y lo que muestra al pasar el ratón. Dificultad creciente: la primera tiene un hueco, las del acto IV, cadenas de cuatro pasos con subproductos. Ninguna procedural.

## Reglas comunes

| Tema | Decisión |
| --- | --- |
| Qué muestra al pasar el ratón | Nombre, qué entra, qué sale y qué admite cada pieza; sin texto de ayuda |
| De dónde sale la pieza | La fabrica el jugador con la receta normal |
| Tiempo para despertar | 60 s seguidos al ritmo correcto |
| Cómo se nota que despierta | Vuelve el color, suena la sirena de la mina y habla la radio |
| Recompensa de una ruina grande | Tecnología exclusiva, un mensaje de radio y a veces un tramo de vía |
| Ayuda si te atascas | La radio da una pista velada a los 20 min y otra más clara a los 40 |
| Fallar | La máquina equivocada se para con su icono de estado y se quita sin perder nada |
| Planos | Prohibidos dentro de la ruina, libres fuera |

| <img src="../art/screens/factorio-screens/pumphouse-before.png" width="440" alt="Casa de bombas dormida"> | <img src="../art/screens/factorio-screens/pumphouse-after.png" width="440" alt="Casa de bombas despierta"> |
|---|---|
| _Casa de bombas de Ermita dormida (v0.5.9, terreno anterior a Nauvis)_ | _La misma, despierta: aparece la veta profunda de Ermita (v0.5.9)_ |

## Primera ruina: el lavadero del Pozo Ermita

| Tema | Decisión |
| --- | --- |
| Qué falta | Una máquina entera: el lavadero |
| Trampa | La electricidad sale después del hueco, así que solo funciona una máquina que queme carbón |
| Receta del lavadero | 10 carbón bruto + 20 agua en 2 s → 7 carbón lavado + 3 piedra; carbón lavado a 6 MJ (normal: 4 MJ) |

En el prototipo el hueco es de 3×3 y el lavadero se fabrica con horno + 5 engranajes + 5 tubos (apuesta de v0.2, aceptada en tarjeta el 15 dic).

| <img src="../art/screens/act1-ruins/washery-boiler-close.png" width="300" alt="Hueco marcado del lavadero"> | <img src="../art/screens/playtest/guide-02-washery.png" width="300" alt="Guía en el lavadero"> | <img src="../art/screens/playtest/guide-06-washery-woke-news.png" width="300" alt="Lavadero despierto"> |
|---|---|---|
| _El hueco de 3×3 marcado entre la cinta de la bocamina y la caldera (v0.5.11, terreno anterior a Nauvis)_ | _La guía de inicio en el lavadero, paso 2 de 11: pasa el ratón por las máquinas grises (v0.9.6)_ | _Lavadero despierto: la guía y Morwen lo cuentan (v0.9.6)_ |

![Tomas del sprite del lavadero](../art/docs/tomas-lavadero.png)

_Sprite del lavadero: maqueta de Blender y las seis tomas; en rojo, la 4, la que lleva el mod (v0.5.0). Ninguna captura del juego lo enseña aún puesto en la ruina._

**Apuesta (16 dic 2026, Claude):** la guía de inicio ([prototipo.md](prototipo.md)) acompaña al jugador hasta el lavadero y le dice que pase el ratón por las máquinas y que fabrique lo que falta, pero no nombra la pieza: el acertijo sigue siendo suyo.

**Apuesta (17 dic 2026, Claude, tras dos partidas a ciegas de v0.9.5; código en `scripts/lib.lua`, `washery.lua`, `pumphouse.lua`, `limekilns.lua` y `data.lua`):** la regla común «al pasar el ratón: qué entra y qué sale» no se cumplía: la bocamina solo enseñaba su cofre y un horno de cal dormido no decía nada. Ahora:

- Cada pieza de una ruina dormida (lavadero, casa de bombas y caleras) añade a su línea de estado qué entra o qué sale: «Dormant. Coal from the belt into the marked square.», «Dormant. Stone in, stone bricks out; it needs no fuel. All three kilns have to keep burning.». Habla del «recuadro marcado», nunca de la pieza que falta. Textos: `locale/*/the-old-company.cfg`, sección `[toc-hover]`.
- El recuadro marcado es algo que se puede señalar: «Missing piece (3 × 3)» en el lavadero y «Missing piece (2 × 1)» en la casa de bombas, con la descripción «Something is missing here, 3 tiles by 3…». No choca con nada (la pieza se pone encima) y desaparece al despertar la ruina.
- Las piezas propias tienen descripción: bocamina, horno de cal, pozo inundado, desagüe, pila de ladrillos, vagoneta del plano (sin explicar el acertijo del peso).
- La guía de inicio llega ahora hasta el plano inclinado ([prototipo.md](prototipo.md)) y sigue sin nombrar ninguna pieza.
- **Apuesta (17 dic 2026, Claude, tras la segunda ronda de partidas a ciegas; `scripts/guide.lua`):** en la casa de bombas la guía nombra la investigación que da su pieza (Fluid handling y las tres anteriores) y que lleva motores, hechos en una máquina de ensamblaje; la máquina sigue sin nombrarse. Es el límite de la regla: esa pieza no se deduce mirando la ruina sino el árbol tecnológico, y sin esto solo la encontraba quien conocía el juego base. Las demás ruinas no nombran ni investigación ni ingredientes.

**Apuesta (17 dic 2026, Claude, tras la tercera ronda de partidas a ciegas, v0.9.7):** dos piezas dicen un poco más al pasar el ratón, sin dar la solución entera:

- **Plano inclinado:** las dos vagonetas dicen la regla del cable y lo que lleva cada una mientras la ruina duerme: «A loaded tub at the top runs down and hauls the other one up; the top must be heavier. Top 0 · foot 600 · runs 0 of 3» (en marcha: «On the rope: the heavier tub is going down»). No dice cuánto cargar ni con qué. Los dos jugadores lo resolvieron probando; uno cargó primero la de abajo. **Apuesta (18 dic 2026, Claude, tras la sexta y la séptima ronda):** dice además que el peso es el número de objetos, sean los que sean, y que lo que lleva una vagoneta se queda en ella (un veterano lo encontró arbitrario y otro preguntó si había perdido 730 placas de cobre). Se eligió decirlo y no pasar a un peso por objeto: el acertijo es de contar, y con pesos haría falta una tabla que el jugador no ve. Código: `scripts/incline.lua`.
- **Caleras:** la perforadora de la Compañía dice «The Company's only drill here, and one drill can't keep three kilns lit», como la pista clara xL2. La pieza que falta en las caleras es precisamente más perforadoras, así que la frase no dice cuántas ni dónde.

| <img src="../art/screens/act1-ruins/incline-tub-close.png" width="440" alt="Vagoneta arriba del plano inclinado"> | <img src="../art/screens/playtest/guide-09-limekilns.png" width="440" alt="Las caleras"> |
|---|---|
| _Vagoneta «arriba» del plano inclinado (v0.5.11, terreno anterior a Nauvis)_ | _Las caleras: los tres hornos y la cinta, con la guía, paso 9 de 11 (v0.9.6)_ |

**Apuesta (17 dic 2026, Claude, mismo motivo):** la pista velada sale a los **10 min** de atasco y la clara a los **20** (antes 20 y 40, la fila de arriba). Ver [radio.md](radio.md).

## Descartado

- Receta oculta o proporción equivocada como primer acertijo: se guardan para ruinas posteriores.
- Ruinas que dan la pieza gratis o averiada: quitan la parte de fabricar.
- Botón de pista: rompe el «sin texto»; la radio hace ese papel.

## Cómo se hace en el código

Para dormir una máquina: `disabled_by_script`, `operable`, `minable_flag`, `destructible` y `custom_status` (no escribir `active` ni `minable`). Para despertarla al colocar la pieza: `on_built_entity` con filtro por nombre. Las ruinas se colocan con `create_entity` desde tablas de datos (`layout.lua`), no con cadenas de plano. Detalle por ruina en [prototipo.md](prototipo.md).

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** ruinas grandes de los actos III y IV y la del epílogo en [acto3.md](acto3.md), [acto4.md](acto4.md) y [epilogo-impl.md](epilogo-impl.md). Reglas añadidas tras las partidas de prueba del 17 dic: el hueco es una placa que se puede señalar (`toc-gap-<an>x<al>`), lo que pide investigar lo dice el hueco, y el reloj de atasco solo corre cuando la ruina se puede resolver.

- Nombre definitivo del pozo: «Pozo Ermita» es provisional.
- Diseñar el resto de ruinas grandes (actos III y IV), el muelle de Saint Orrin y las 8 ruinas menores (nombres y sitio).

## Fuentes

Jonathan Blow (The Witness), Zollverein, cribas hidráulicas, Pozo Sotón, API de Factorio: en la sección Investigación del boceto.
