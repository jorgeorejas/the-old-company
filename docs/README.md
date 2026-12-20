# Diseño de The Old Company

<p align="center"><img src="../art/docs/valle-plano.png" width="820" alt="Plano del Valle con las ruinas y los pueblos de los actos I y II"></p>

_El Valle de los actos I y II sobre el terreno vigente (Nauvis, semilla 8960000): ruinas del acto I en rojo, las del acto II en azul, pueblos, apeaderos y la vía vieja de la Compañía. v0.10.0; lo saca `python3 art/docs/make.py`._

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

**Apuesta (20 dic 2026, Claude):** la regla vale también para la prosa en español de estas docs; las citas, el código y los nombres en inglés que enseñan las pruebas se quedan como están; lo que solo trae Space Age se dice «de Space Age», no «del juego base» ([decisiones.md](decisiones.md#20-dic-2026-castellano-en-las-docs)).

La auditoría que aplicó la regla a todo el texto (v0.14.6) está resumida en [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).

## De un vistazo

Una imagen por área; cada una lleva a su página.

<table>
<tr>
<td width="33%" valign="top"><a href="ruinas.md"><img src="../art/screens/playtest/guide-02-washery.png" width="260" alt="Lavadero dormido con el hueco marcado"></a><br><b><a href="ruinas.md">Ruinas</a></b><br><i>Lavadero de carbón de Ermita dormido: el hueco marcado y la guía de inicio (paso 2 de 11), v0.9.6</i></td>
<td width="33%" valign="top"><a href="radio.md"><img src="../art/screens/radio-left/radio-panel.png" width="160" alt="Ventana de la radio con tres mensajes"></a><br><b><a href="radio.md">Radio</a></b><br><i>El relé 7 de Morwen Hale con los tres primeros mensajes, en español, v0.5.10</i></td>
<td width="33%" valign="top"><a href="pueblos.md"><img src="../art/screens/act2-guide/grindle-row.png" width="260" alt="Grindle Row desde arriba"></a><br><b><a href="pueblos.md">Pueblos</a></b><br><i>Grindle Row: casas en ruinas, el almacén y la costa, v0.9.7</i></td>
</tr>
<tr>
<td valign="top"><a href="mapa.md"><img src="../art/screens/valle-nauvis/estrecho.png" width="260" alt="Estrecho de Ermita con la calzada sumergida"></a><br><b><a href="mapa.md">Mapa</a></b><br><i>Estrecho de Ermita con la calzada sumergida, terreno de Nauvis, v0.8.0</i></td>
<td valign="top"><a href="records.md"><img src="../art/screens/records/records-halt-wall.png" width="260" alt="Muro de placas de récords"></a><br><b><a href="records.md">Récords</a></b><br><i>Muro de placas de Ermita iron works: la placa de hierro, batida (63/min), v0.10.0</i></td>
<td valign="top"><a href="ruinas-senales.md"><img src="../art/screens/tallymans/tallymans-dormant-test.png" width="260" alt="Trenes fantasma en Tallyman's Crossing"></a><br><b><a href="ruinas-senales.md">Ruinas de señales</a></b><br><i>Tallyman's Crossing dormida: los trenes fantasma en el cruce, v0.9.10</i></td>
</tr>
<tr>
<td valign="top"><a href="prototipo.md"><img src="../art/screens/act2-close/halt-train.png" width="260" alt="Tren parado en Grindle Row Halt"></a><br><b><a href="prototipo.md">Prototipo</a></b><br><i>Un tren en Grindle Row Halt, con la radio y las metas del acto II (7 de 9), v0.9.9</i></td>
<td valign="top"><a href="arte.md"><img src="../art/proceso/sprites-sheet.png" width="260" alt="Los siete sprites del mapa"></a><br><b><a href="arte.md">Arte</a></b><br><i>Los siete sprites del mapa que lleva el mod, con su sombra, v0.9.5</i></td>
<td valign="top"><a href="proceso/pruebas-a-ciegas.md"><img src="../art/screens/playtest/guide-08-next-ruins.png" width="260" alt="Guía de inicio con dos ruinas nuevas"></a><br><b><a href="proceso/pruebas-a-ciegas.md">Pruebas a ciegas</a></b><br><i>Guía de inicio, paso 8 de 11: el lavadero ha despertado y salen dos ruinas nuevas, v0.9.6</i></td>
</tr>
</table>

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
| [mods.md](mods.md) | Mods externos que entran en el paquete de mods | Decidido 16 dic |
| [mods-prueba.md](mods-prueba.md) | Abandoned Ruins y Cargo Ships probados en la partida, con capturas | Prueba 16 dic |
| [prototipo.md](prototipo.md) | Estado del mod jugable (actos I y II) | Vivo |
| [herramientas.md](herramientas.md) | Pruebas sin ventana, capturas, e2e, semillas | Vivo |
| [publicar.md](publicar.md) | Empaquetar el mod, probar el zip y subirlo al portal de mods; licencia y ficha | Apuesta 20 dic |
| [rendimiento.md](rendimiento.md) | Lo que cuesta el mod encima de una base grande: cifras, lo que más cuesta, lo arreglado y `e2e_perf` | Medido 19 dic |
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
- **Imágenes de estas páginas:** salen de `art/` (capturas en `art/screens/`, sprites, iconos y hojas de `art/proceso/`) con rutas relativas, sin mover ni renombrar nada. Las compuestas (plano del Valle, tomas de cada sprite, antes y después) están en `art/docs/` y se vuelven a sacar con `python3 art/docs/make.py`. Cada imagen lleva un pie con qué enseña y de qué versión es.
