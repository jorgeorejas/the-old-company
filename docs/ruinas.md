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

## Primera ruina: el lavadero del Pozo Ermita

| Tema | Decisión |
| --- | --- |
| Qué falta | Una máquina entera: el lavadero |
| Trampa | La electricidad sale después del hueco, así que solo funciona una máquina que queme carbón |
| Receta del lavadero | 10 carbón bruto + 20 agua en 2 s → 7 carbón lavado + 3 piedra; carbón lavado a 6 MJ (normal: 4 MJ) |

En el prototipo el hueco es de 3×3 y el lavadero se fabrica con horno + 5 engranajes + 5 tubos (apuesta de v0.2, aceptada en tarjeta el 15 dic).

**Apuesta (16 dic 2026, Claude):** la guía de inicio ([prototipo.md](prototipo.md)) acompaña al jugador hasta el lavadero y le dice que pase el ratón por las máquinas y que fabrique lo que falta, pero no nombra la pieza: el acertijo sigue siendo suyo.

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
