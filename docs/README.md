# Diseño de The Old Company

Documentación de diseño del mod (nombre de trabajo anterior: «Herencia»). Los documentos de diseño van en español; el contenido del juego, en inglés, con su traducción al español siempre al día en `mod/the-old-company/locale/`.

Esta carpeta es la referencia: si algo del juego o del diseño cambia, se cambia aquí en el mismo PR (ver [Cómo mantener esta carpeta](#cómo-mantener-esta-carpeta)). Los bocetos jugables y los resúmenes originales viven en claude.ai y se enlazan desde cada página.

## Cómo se diseña

Cada área se abre con un boceto jugable (una página web con un simulador y preguntas dentro), Jorge contesta o acepta las apuestas en el chat, y el área se cierra con un resumen de decisiones. Jorge es el director: todas las decisiones de estos documentos son suyas salvo las marcadas como **apuesta**, que propuso Claude y nadie ha confirmado todavía. El 17 dic 2026 Jorge delegó en Claude el diseño de los actos III y IV, los récords y el epílogo («I trust your design decisions»): esas cuatro páginas son apuestas enteras, marcadas una a una.

Marcas que se usan en todas las páginas:

- **Decidido (fecha, quién, dónde):** cerrado por Jorge.
- **Apuesta:** propuesta de Claude, en el juego o en el diseño, sin confirmar.
- **Pendiente:** sin decidir o sin hacer.
- **Histórico:** se decidió y luego se sustituyó; se deja para entender el código y las capturas antiguas.

## Idioma

**Decidido (19 dic 2026, Jorge en el chat, «Los textos deben ser en castellano no en español latino»).** El español del juego (`locale/es-ES`), el de la radio en [radio-guion.md](radio-guion.md) y el de `marketing/es/` es castellano peninsular:

- **Los términos del juego, los del es-ES oficial de Factorio** (`data/*/locale/es-ES/` de la instalación, solo para leer): petróleo crudo, pesado y ligero (no «aceite»), motor de vapor, bomba costera, perforadora a combustión, paquete de ciencia, torreta ametralladora, vía, barra de acero, Vulcano, centro de mando; los nombres de las tecnologías, en español (Trenes, Procesamiento de petróleo, Módulo de calidad…); los menús, como los dice el juego (Ajustes > Configuración de mods, el modo libre). Los nombres propios del Valle y de la Compañía (Grindle Row, Upcast Station…) y «Space Age» se quedan en inglés, igual que las cabeceras del changelog (`Features:`, `Bugfixes:`…), que el portal exige así.
- **Pretérito perfecto para lo reciente** o de hoy («la baliza ha encontrado», «les he dicho»); el indefinido, para el pasado cerrado (los tiempos de la Compañía, la abuela de Morwen).
- **Comillas «»**, con “ ” dentro si hace falta; número con punto de millar (1.200) y espacio antes del % (10 %).
- **Vosotros** para varios y **tú** para el jugador, con el género neutro («te doy la bienvenida», «llevar 10 minutos sin avanzar», no «bienvenido» ni «atascado»).
- **Léxico de España:** cotilleo, en directo, de media, del juego base, cierre inesperado, gráficos; nada de calcos del inglés («Eso es sincero», «parecen cuidado»). Morwen habla un castellano llano de mayor de pueblo.

La auditoría que aplicó la regla a todo el texto (v0.14.6) está resumida en [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).

## Índice

| Página | Qué cubre | Estado |
| --- | --- | --- |
| [prd.md](prd.md) | PRD original (copia) y lo que ha cambiado desde entonces | Base |
| [decisiones.md](decisiones.md) | Registro de decisiones por fecha | Vivo |
| [ruinas.md](ruinas.md) | Ruinas como acertijos: reglas comunes y la primera ruina | Cerrada 15 dic |
| [radio.md](radio.md) | La radio de Morwen Hale: voz, ritmo, giros | Cerrada 15 dic |
| [radio-guion.md](radio-guion.md) | Guion completo (mensajes 11–43, epílogo, postales) | Aprobado 15 dic |
| [pueblos.md](pueblos.md) | Pueblos, demanda, caducidad y Confianza | Cerrada 15 dic |
| [records.md](records.md) | Récords de la Compañía | Cerrada 15 dic |
| [mapa.md](mapa.md) | Mapa del Valle: zonas por acto, terreno actual (Nauvis, semilla 8960000) y versiones anteriores | Cerrada; terreno cambiado 16 dic |
| [islas.md](islas.md) | Etapa «Valle por islas» (sustituida por el terreno de Nauvis) | Histórico |
| [ruinas-senales.md](ruinas-senales.md) | Las cuatro ruinas de señales | 1–2 cerradas, 3–4 apuestas |
| [epilogo.md](epilogo.md) | Epílogo orbital y los dos finales | Cerrada 15 dic |
| [acto3.md](acto3.md) | Acto III, la costa de Saltmouth: sitios, cuatro ruinas, pueblos, radio 27–35, guía | Apuesta 17 dic |
| [acto4.md](acto4.md) | Acto IV, Number One Works: horno alto, decisión, vieja plataforma de lanzamiento | Apuesta 17 dic |
| [records-impl.md](records-impl.md) | Cómo se construyen los récords; Tallyman's Crossing y la placa de Emsbach (restos del acto II) | Apuesta 17 dic |
| [epilogo-impl.md](epilogo-impl.md) | Cómo se construyen el epílogo, Upcast Station, los dos finales y la victoria | Apuesta 17 dic |
| [epilogo-spike.md](epilogo-spike.md) | Prueba en el juego de las API del epílogo (planeta, Upcast, cohete, cápsulas, victoria, calidad, cables) | Prueba 17 dic; cambios = apuestas |
| [arbol.md](arbol.md) | Árbol tecnológico: llaves, patentes | Cerrada 16 dic |
| [mods.md](mods.md) | Mods externos que entran en el pack | Decidido 16 dic |
| [mods-prueba.md](mods-prueba.md) | Abandoned Ruins y Cargo Ships probados en la partida, con capturas | Prueba 16 dic |
| [prototipo.md](prototipo.md) | Estado del mod jugable (actos I y II) | Vivo |
| [herramientas.md](herramientas.md) | Pruebas sin ventana, capturas, e2e, semillas | Vivo |
| [arte.md](arte.md) | Cómo se hacen los sprites | Vivo |

Proceso de creación y materiales (ver [proceso/README.md](proceso/README.md)):

| Página | Qué cubre | Estado |
| --- | --- | --- |
| [proceso/diario.md](proceso/diario.md) | Diario de creación: hitos, decisiones, capturas y lo que se tiró, día a día | Vivo |
| [proceso/arte.md](proceso/arte.md) | Making-of del arte: sprites, iconos, tomas y descartes | Vivo |
| [proceso/pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md) | Pruebas con jugadores IA a ciegas: método y rondas | Vivo |
| [../marketing/](../marketing/README.md) | Kit de marketing en inglés y español: key art, portal, FAQ, posts, tráiler | Apuesta 17 dic |

Datos técnicos que ya estaban aquí:

- [acto1-layout.lua](acto1-layout.lua): plano del acto I a escala, del boceto del 15 dic (coordenadas anteriores al traslado a Nauvis; las vigentes están en `mod/the-old-company/layout.lua`).
- [rail-geometry-2.1.md](rail-geometry-2.1.md): geometría de vías de Factorio 2.1 medida en el juego.

## Las ocho decisiones de partida (15 dic 2026, Jorge)

1. Nombre: **The Old Company** (antes «Herencia»), en inglés por si se publica.
2. Ambientación: mezcla ficcionada de cuencas mineras europeas (Asturias, Ruhr, Gales).
3. Radio: solo guionizada (Claude en directo, descartado).
4. Duración: ~36 h de arco con epílogo, flexible, más 15–25 h de secundarias opcionales.
5. Capa acumulativa: récords con mejoras permanentes, sin reinicios.
6. Final: dos finales, se decide en el horno alto.
7. Planos: prohibidos dentro de las ruinas, libres fuera.
8. Inicio: directamente en el Valle, planeta propio de Space Age.

Jorge juega en modo pacífico, sin combate, en un Mac con Factorio Space Age 2.1.

## Cómo mantener esta carpeta

- **Cada PR que cambie diseño o comportamiento del juego actualiza `docs/`** en el mismo PR: la página del área y, si hay una decisión nueva, [decisiones.md](decisiones.md).
- Una decisión se apunta con fecha, quién la tomó y dónde (tarjeta, hilo, boceto). Si Jorge no la ha confirmado, va como **apuesta**.
- Lo sustituido no se borra: pasa a una sección **Histórico** con la fecha del cambio.
- Si cambia un resumen o boceto en claude.ai, se copia aquí lo que cambie; esta carpeta manda para quien trabaja en el repo.
- **Cada PR añade una entrada a [proceso/diario.md](proceso/diario.md)** con sus capturas (en `art/screens/<tema>/`), aunque no cambie el diseño: qué se hizo, qué decidió Jorge y qué quedó como apuesta.
- **Cada cambio de arte** (sprite, icono, toma elegida o descartada) actualiza [proceso/arte.md](proceso/arte.md) y vuelve a sacar las hojas con `python3 art/proceso/hojas.py`.
- **Cada versión nueva del mod** añade su entrada a `mod/the-old-company/changelog.txt` (inglés, el que enseña el juego) y a `marketing/es/changelog.txt`, además de la tabla de [prototipo.md](prototipo.md). Si cambia algo que cuentan los textos de `marketing/`, se cambian también, en los dos idiomas.
- El material de proceso y de marketing usa solo hechos del repo y nuestras capturas y sprites; nada de imágenes generadas por IA.
