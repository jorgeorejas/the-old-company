# PRD (copia)

> Copia del Claude Doc [PRD — Mod de Factorio «The Old Company»](https://claude.ai/artifact/HPNLwSTSxvAhxFoy5A7W4M), tomada el 16 dic 2026 (v0.2, 15 dic 2026). Es el documento de partida: las áreas cerradas después mandan sobre él donde difieran. Lo que ya ha cambiado está en [la nota de abajo](#lo-que-ya-ha-cambiado-desde-el-prd).

## Lo que ya ha cambiado desde el PRD

- **Versión del juego:** se desarrolla para Factorio 2.1 (Jorge tiene Space Age 2.1.25); 2.1 no carga mods marcados 2.0. Ver [prototipo.md](prototipo.md).
- **La Ingeniera** se llama Morwen Hale y emite desde el relé 7 ([radio.md](radio.md)). Son 43 mensajes de arco, 9 de epílogo y 3 postales.
- **Acto I:** el lavadero es la *primera* ruina, no la final; el acto I lo cierra el plano inclinado ([mapa.md](mapa.md)).
- **Récords:** la primera marca da +10 % de productividad por receta, no +5 % de velocidad, que no existe por receta en 2.x ([records.md](records.md)).
- **Mapa:** ya no es un valle de río dibujado a mano sino terreno de Nauvis con semilla fija ([mapa.md](mapa.md)).
- **Formato:** se juega como escenario del mod; las partidas normales no se tocan ([prototipo.md](prototipo.md)).
- **Ruinas de señales y árbol tecnológico:** áreas nuevas que el PRD solo apuntaba ([ruinas-senales.md](ruinas-senales.md), [arbol.md](arbol.md)).

![El Valle en tres pasos](../art/docs/valle-evolucion.png)

_Del valle de río dibujado que pedía el PRD (esquema del 15 dic, v0.7.4) al terreno de Nauvis con semilla fija (8960000, v0.8.0, el vigente), pasando por el Valle por islas. Las imágenes de esta copia no están en el PRD original: se añadieron para enseñar cómo ha quedado cada idea en el prototipo._

---

## Resumen

«The Old Company» (nombre de trabajo anterior: Herencia) es un mod para Factorio 2.0, con todo el contenido del juego en inglés, en el que llegas a un valle donde otra colonia industrial ya fracasó: sus fábricas en ruinas son acertijos sin texto que hay que entender para reactivarlas, una radio cuenta qué pasó y unos pueblos supervivientes piden mercancías por tren. Objetivo: una partida de unas 30 horas con principio, nudo y final.

Es software para un solo jugador en sentido literal: se diseña para un perfil concreto, no para el portal de mods. Eso permite fijar la dificultad, el tono y hasta el contenido de los capítulos sin compromisos, y regenerar partes entre sesiones según cómo se esté jugando.

## El jugador

Un único jugador: Jorge. Cada pilar sale de un juego que ya le funciona; lo que no le funciona marca los límites.

| Le gusta | Qué nos llevamos |
| --- | --- |
| Factorio, sobre todo trenes y señales | La logística sigue siendo el centro; nada de reescribir recetas base |
| The Witness | Acertijos que se enseñan solos, sin texto ni tutorial |
| Firewatch | Una voz por radio y una historia que se descubre, no que se lee en menús |
| Transport Fever, Cities: Skylines | Asentamientos con demanda que crecen si los abasteces |
| Exponential Idle, AdVenture Communist | Una capa de progreso acumulativo, con números que suben |
| Juegos largos con historia (20–40 h) | Un arco cerrado de unas 30 h con final |
| ColonyForge (su modpack de Minecraft) | Experiencia previa con misiones guionizadas y un personaje de lore |

Lo que evita: modpacks pesados que hunden el rendimiento, rutina sin propósito, tutoriales que lo explican todo. Juega en un Mac con chip M5.

## Concepto y premisa

La Cápsula aterriza en el Valle, un planeta templado donde hace décadas operó la Compañía: minas de carbón, castilletes, un horno alto, un cargadero junto al mar. La Compañía se fue de golpe y dejó todo a medio parar.

La estética de las ruinas mezcla cuencas mineras europeas ficcionadas (Asturias, el Ruhr, los valles de Gales): nombres, logotipos y lugares inventados, nada real copiado.

- **El misterio:** por qué se fue la Compañía y qué dejó sin terminar en el horno alto.
- **La voz:** la Ingeniera, última técnica que se quedó. Habla por radio con mensajes grabados que se desbloquean al reactivar instalaciones. Más tarde contesta.
- **El final:** al llegar al horno alto, el jugador decide si termina la obra de la Compañía o la desmantela para los pueblos. Dos finales cortos, sin cohete obligatorio.

## Pilares de diseño

Cuatro pilares; si una idea no sirve a uno de ellos, no entra.

### 1. Ruinas que se leen, no que se explican

Cada ruina es una línea de producción fantasma: entidades en gris con huecos. Faltan máquinas, una receta está oculta o la proporción es incorrecta. El jugador observa qué entra y qué sale y deduce lo que falta. Cuando la línea produce al ritmo correcto durante 60 segundos, la ruina despierta.

- Sin texto de ayuda. La única pista es la propia ruina y lo que muestra al pasar el ratón.
- Dificultad creciente: la primera ruina tiene un hueco; las del acto IV, una cadena de cuatro pasos con un subproducto que hay que reciclar.
- Recompensa: una tecnología que no se puede investigar de otra forma, un mensaje de radio y a veces un tramo de vía restaurado.
- Unas 20 ruinas diseñadas a mano. Ninguna procedural.

<img src="../art/screens/playtest/guide-02-washery.png" width="480" alt="Lavadero dormido con el hueco marcado">

_Así es hoy la primera ruina: el lavadero de carbón de Ermita, una línea en gris con el hueco marcado (el cuadro blanco), v0.9.6. La ventana es la guía de inicio, que se añadió después del PRD._

### 2. La radio

Unos 40 mensajes de la Ingeniera, de 2 a 5 frases, en una ventana propia con sonido de estática. Se disparan por hitos, nunca por tiempo. En 6 momentos ofrece dos respuestas que cambian su tono y pesan en el final.

<img src="../art/screens/radio-left/radio-panel.png" width="260" alt="Ventana de la radio">

_La radio en el prototipo: el relé 7 de Morwen Hale con los tres primeros mensajes, en español, v0.5.10._

### 3. Pueblos que piden

Cinco asentamientos fijos en el mapa, cada uno con una estación y una lista de demanda que cambia por etapas (carbón, luego ladrillo, luego conservas, luego piezas). Si los abasteces, crecen y te dan Confianza, el recurso que pagan las reparaciones grandes. Cada pueblo emite su demanda como señal de circuito, para automatizar el reparto con trenes.

<img src="../art/screens/act2-guide/grindle-bricks-goal-goals.png" width="260" alt="Ventana de metas con la demanda de Grindle Row">

_Grindle Row en la etapa 2: pide ladrillos además de carbón y lleva 114 de Confianza (ventana de metas del acto II, v0.9.7)._

### 4. Los récords de la Compañía

La Compañía dejó sus cifras de producción en placas de bronce: «900 placas de hierro por minuto en el año 31». Superar cada récord da una mejora permanente pequeña (+5 % de velocidad en esa cadena, por ejemplo). Es la capa acumulativa: siempre hay un número que batir, sin reinicios obligatorios.

<img src="../art/screens/records/records-halt-wall.png" width="480" alt="Muro de placas de récords">

_Las placas en el prototipo: muro de Ermita iron works, con la placa de hierro de la Compañía (60/min, año 12) ya batida y la de cobre contando, v0.10.0. La mejora final no es la del PRD (ver arriba)._

## Bucle principal

Una vuelta dura entre 30 y 90 minutos y se repite unas 20 veces a lo largo de la partida.

1. Explorar hasta encontrar una ruina o un pueblo nuevo.
2. Observar la ruina y deducir qué le falta.
3. Fabricar en tu fábrica lo necesario y llevarlo hasta allí, a menudo en tren.
4. Reactivarla: se desbloquea tecnología, suena la radio y se abre zona.
5. Ampliar la fábrica para abastecer a los pueblos y batir algún récord.
6. La Confianza ganada paga la siguiente reparación grande, y se vuelve al paso 1.

## Arco y duración

Cuatro actos y un epílogo, unas 36 horas de arco principal, como referencia y no como límite. Las misiones secundarias opcionales pueden sumar otras 15–25 horas. Cada acto abre una zona del Valle y termina con una ruina grande.

| Acto | Horas | Zona | Qué aprende el jugador | Ruina final |
| --- | --- | --- | --- | --- |
| I. Llegada | 0–5 | El pozo junto a la Cápsula | Leer una ruina; vapor y primeras placas | El lavadero de carbón |
| II. Las cuencas | 5–15 | Tres valles mineros | Trenes entre valles; primeros dos pueblos | El castillete del pozo Maestro |
| III. La costa | 15–25 | Puerto y cargadero | Petróleo, demanda variable, cinco pueblos | El cargadero de mineral |
| IV. El horno alto | 25–32 | La fábrica central | Cadenas largas con subproductos | El horno alto y la decisión final |
| Epílogo. La órbita | 32–36 | Estación orbital de la Compañía | Plataformas espaciales | Restaurar la estación y viajar a Nauvis |

Después se sigue jugando Space Age normal, con récords y pueblos todavía activos en el Valle.

### Misiones secundarias

Seis tipos de misión opcional alargan la partida entre 15 y 25 horas. Ninguna bloquea el arco principal y todas usan los cuatro pilares, no sistemas nuevos.

| Misión | Se abre en | Horas extra | Qué es | Recompensa |
| --- | --- | --- | --- | --- |
| Ruinas menores | Acto I | 6–8 | Ocho acertijos pequeños repartidos por el Valle, de una hora cada uno | Una mejora permanente y una caja del archivo cada una |
| Cajas del archivo | Acto I | 2–3 (solapadas) | Documentos en las ruinas menores que abren mensajes de radio extra sobre el pasado de la Ingeniera | Historia; el epílogo los menciona |
| Encargos especiales | Acto II | 4–6 | Pedidos puntuales de los pueblos (fiestas, invierno, una boda) con plazo y mercancía que caduca | Recetas de calidad y favor del pueblo |
| Cruces sin señalizar | Acto II | 3–4 | Nudos de vías elevadas abandonados que hay que volver a señalizar | Atajos de tren entre valles |
| El pueblo vacío | Acto III | 3–5 | Un sexto pueblo abandonado que se repuebla abasteciéndolo poco a poco | Un pueblo más con su propia demanda |
| Récords ocultos | Tras el Acto IV | Abierto | Los récords más altos de la Compañía, que solo aparecen al acabar la historia | Mejoras de calidad legendaria |

Las secundarias no cambian qué finales están disponibles. Sí cambian lo que dice la radio en el epílogo y el estado de los pueblos al terminar.

## Alcance técnico y rendimiento

Un mod de Factorio 2.0 en Lua que incluye su propio escenario con un mapa hecho a mano. Requiere Space Age.

- **Formato:** escenario dentro del mod, no partida libre. Los acertijos y los pueblos necesitan posiciones fijas; un mapa aleatorio los rompería.
- **Ruinas:** se colocan por código a partir de planos guardados como datos, con entidades fantasma y máquinas averiadas. El script comprueba cada 60 ciclos de simulación lo producido por las máquinas de la ruina.
- **Radio y pueblos:** ventanas propias en la interfaz del juego. Textos en tablas de datos separadas del código, para editarlos sin tocar la lógica.
- **Rendimiento:** presupuesto de script por debajo de 0,3 ms por ciclo de media; 60 actualizaciones por segundo en el M5 hasta unas 300 ciencias por minuto. No se busca la megafábrica.
- **El bucle n=1:** el mod no puede leer archivos en partida, pero sí escribirlos. Al guardar, deja un diario de la sesión (ruinas resueltas, tiempo atascado en cada una, respuestas a la radio). Entre sesiones, Claude lo lee y ajusta los datos del siguiente acto: pistas visuales si una ruina costó demasiado, el tono de la Ingeniera según tus respuestas.
- **Desarrollo:** repositorio en GitHub, Claude Code escribe el código y una prueba automática arranca el escenario sin interfaz para comprobar que carga.

## Cómo entra Space Age

El Valle es un planeta propio, añadido al sistema solar de Space Age, y la partida empieza ahí, no en Nauvis. Cada mecánica de la expansión entra solo donde sirve a un pilar.

| Mecánica de Space Age | Dónde se usa | Pilar |
| --- | --- | --- |
| Vías elevadas | Ruinas de cruces ferroviarios a dos niveles que hay que resignalizar | Ruinas |
| Caducidad | Los pueblos piden conservas y pan que caducan: la demanda premia rutas cortas y trenes puntuales | Pueblos |
| Calidad | Batir un récord de la Compañía desbloquea una receta de calidad superior para esa cadena | Récords |
| Plataformas espaciales | La estación orbital abandonada de la Compañía es el epílogo | Arco |
| Planetas por mod | Hay mods 2.0 que ya añaden planetas con viajes entre mundos, como [Stellar Foundry](https://mods.factorio.com/mod/stellar-foundry) | Técnico |

Tras el final, la estación restaurada viaja a Nauvis y la partida sigue como una de Space Age normal, con el Valle como base de origen.

## Fuera de alcance

- Recetas nuevas o reescritas de la base: es Factorio puro con capas encima.
- Contenido propio en los otros planetas de Space Age: se juegan tal cual tras el final.
- Multijugador.
- Voces grabadas: la radio es texto con sonido ambiente.
- Combate: el mapa no tiene enemigos, como en tus partidas.
- Publicación en el portal de mods como objetivo.

## Referencias

Mods existentes que ya resuelven trozos de la idea. Ninguno junta ruinas, narrativa y demanda en un arco cerrado.

| Mod | Qué hace | Qué nos llevamos | Qué evitamos |
| --- | --- | --- | --- |
| [Story Missions](https://mods.factorio.com/mod/Story-Missions) | 10 misiones guionizadas, más de 20 h; en 2.0 exige desactivar Space Age | Que hay público para campañas largas y que funcionan como escenario | Misiones separadas: aquí es un solo mapa continuo |
| [Quest Book](https://mods.factorio.com/mod/quest-book) | Diario con 37 misiones con historia y barras de progreso | El seguimiento de objetivos en una esquina | Objetivos explícitos: las ruinas no se explican |
| [The Ruins Mod](https://mods.factorio.com/mod/AbandonedRuins) | Restos de bases repartidos al azar | Colocar ruinas desde planos guardados como datos | Ruinas aleatorias sin significado |
| [Tycoon](https://mods.factorio.com/mod/tycoon) | Ciudades que crecen si les llevas bienes, con pasajeros entre ellas | Crecimiento por tiempo que se acelera con suministro | Ciudades que se generan solas en sitios inesperados |
| [Colony Builder](https://mods.factorio.com/mod/ColonyBuilder) | Economía simplificada de oferta y demanda | Sus usuarios piden leer la demanda por circuito: lo incluimos desde el principio | Demanda que sube sin explicar por qué |
| [Factorio Transport Tycoon](https://mods.factorio.com/mod/factorio-transport-tycoon) | Contratos de transporte entre asentamientos con recompensas | Recompensa por entrega completada | Moneda genérica: aquí la Confianza solo paga reparaciones |

Sobre la API: la 2.0 cambió bastante la programación de mods respecto a la 1.1 ([registro de cambios](https://forums.factorio.com/115737)), así que se parte de cero en 2.0 y no se reaprovecha código antiguo.

## Hitos, métricas y riesgos

El primer hito es una sola ruina jugable: si ese acertijo no engancha, el resto no se construye.

| Hito | Contenido | Esfuerzo estimado |
| --- | --- | --- |
| H0. Prueba de concepto | Mapa vacío, una ruina con un hueco, un mensaje de radio | 1 fin de semana |
| H1. Acto I | Mapa del primer valle, 4 ruinas, 10 mensajes, diario de sesión | 2–3 semanas |
| H2. Pueblos | Los 2 primeros pueblos, Confianza y señales de demanda | 2 semanas |
| H3. Arco completo | Actos II a IV, récords y los dos finales | 2–3 meses de tardes |

**Cómo sabremos que funciona:** terminas la partida; al menos 3 ruinas te dan un momento de «ah, era eso»; nunca pasas más de 45 minutos atascado en una; el juego no baja de 60 actualizaciones por segundo.

**Riesgos:**

- *Los acertijos se vuelven tablas de proporciones.* Mitigación: cada ruina enseña una idea nueva, no un cálculo más grande.
- *Escribir 40 mensajes buenos.* Mitigación: tú defines la voz de la Ingeniera; Claude escribe borradores y tú recortas.
- *El mapa a mano es caro.* Mitigación: generar el terreno y colocar a mano solo ruinas, pueblos y vías.
- *Una actualización de Factorio rompe el mod.* Mitigación: fijar versión del juego mientras dura la partida.

## Lo que dicen tus partidas

Las partidas personales de Factorio viven en una carpeta del sistema de macOS que no se puede conectar desde aquí. Lo analizado es el proyecto factorio-agent (servidor local, mod agent-lib y la partida del agente) y las conversaciones anteriores sobre tus fábricas.

| Dato | De dónde sale | Qué cambia en el PRD |
| --- | --- | --- |
| Mapa sin enemigos, modo pacífico, sin acantilados y menas a 1,5× | config/map-gen-settings.json | El combate queda fuera del todo, no «reducido» |
| Factorio 2.0.77 de Steam, sin Space Age activo; Mac M5 con 16 GB y 10 núcleos | run/server.log | Ya tienes Space Age y se usa; presupuesto de memoria prudente |
| Ya tienes un mod en Lua (agent-lib) con interfaz remota y un CLI que habla con el servidor por RCON | README.md y control.lua | La infraestructura para que Claude hable dentro del juego ya existe (ver abajo) |
| agent-lib ya consulta las estadísticas de producción cada 300 ciclos | control.lua | El detector de ruinas puede reutilizar ese patrón |
| Atascos pasados con señales de tren (bloques sin señal de tren al final de una cadena, rotonda de un solo bloque) | Conversación de mayo | Los trenes te importan y a la vez te frustran: buen material para acertijos |
| Un centro comercial de robots importado que fallaba por cintas subterráneas de distinto nivel | Conversación de mayo | Usas planos ajenos para lo aburrido: el mod no debe castigarlo fuera de las ruinas |

**Ingeniera en directo: descartada.** Se planteó aprovechar el puente RCON para que Claude escribiera la radio en directo con el estado de la partida. El director prefiere una radio solo guionizada. Se mantiene la idea de las ruinas de señales: un cruce abandonado con trenes bloqueados que hay que resignalizar.

## Decisiones

Las ocho decisiones cerradas por el director el 15 de diciembre de 2026. El arco con epílogo dura unas 36 horas.

| # | Decisión | Elegido | Descartado |
| --- | --- | --- | --- |
| 1 | Nombre del mod | «The Old Company», en inglés (cambiado el 15 de diciembre para publicarlo en el portal) | «El Valle», «La Compañía» |
| 2 | Ambientación de las ruinas | Mezcla ficcionada de cuencas mineras europeas: Asturias, el Ruhr, Gales | Solo Asturias; industria genérica |
| 3 | Radio | Solo guionizada: unos 40 mensajes escritos | Modo en directo con Claude por RCON |
| 4 | Duración del arco | Unas 36 horas de arco, flexible, más 15–25 h de secundarias opcionales | — |
| 5 | Capa acumulativa | Récords con mejoras permanentes, sin reinicios | Reinicio opcional con multiplicador |
| 6 | Final | Dos finales cortos, decisión en el horno alto | Final único; tres o más finales |
| 7 | Planos | Prohibidos dentro de las ruinas, libres en el resto | Libres en todas partes |
| 8 | Dónde empieza la partida | En el Valle, planeta propio de Space Age | En Nauvis, llegando tras el primer cohete |

Siguiente paso propuesto: abrir el área «ruinas como acertijos» con un boceto jugable de la primera ruina (H0) y las preguntas para responder dentro.

Área cerrada (ver [decisiones de las ruinas](https://claude.ai/artifact/21nguNR38jkMVotymmMwJt)): [boceto jugable de la primera ruina, el lavadero](https://claude.ai/artifact/9JCMBcxhQesRyDVWE5tKpY), con 10 preguntas para responder dentro.

Área cerrada (ver [decisiones de la radio](https://claude.ai/artifact/TdCNota7DgDirMLNZC9JNx)): [boceto de la radio](https://claude.ai/artifact/Tvg8eb5ZJd5wtX54ySBPo4), con los 10 primeros mensajes en inglés y 10 preguntas para responder dentro.

Guion completo de la radio: [The Old Company: radio script](https://claude.ai/artifact/9vzQh7JnQFQRevz4WEhbSP), con los mensajes 11 a 43, los 9 del epílogo y 3 postales.

Área cerrada (ver [decisiones de los pueblos](https://claude.ai/artifact/RU8fPtR2moTS99a8kKzpzg)): [boceto de los pueblos](https://claude.ai/artifact/FRA8ZC4zhwP5iqEkv7aJ4f), con un simulador de abastecimiento y caducidad y 10 preguntas para responder dentro.

Área cerrada (ver [decisiones del epílogo orbital](https://claude.ai/artifact/FK6Pjh57ENzoYKkJQxePqz)): [boceto del epílogo](https://claude.ai/artifact/8NymtoHY4zHNEy8uJkvnER), con los dos finales recorribles sobre la estación Upcast y 10 preguntas para responder dentro.

Para analizar tus partidas reales hace falta copiar la carpeta de partidas de Factorio a una carpeta normal (por ejemplo, \~/factorio-saves) o cargar una partida en tu servidor local y consultarla con agent-lib.
