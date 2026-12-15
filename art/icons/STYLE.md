# Estilo de los iconos (como los oficiales de Factorio)

Mirado en los iconos de `data/base/graphics/icons/` y `technology/` (copias locales en `referencias/icons/`, que no se suben).

- **Tamaño.** Iconos de objeto y entidad: 64 × 64 (el archivo oficial trae al lado sus mipmaps de 32, 16 y 8; el mod puede usar solo el de 64). Tecnologías: 256 × 256.
- **Ocupación.** El objeto llena casi todo el cuadro: su lado mayor mide 56–62 px de 64 (piedra 60, horno 54 × 64, cofre de hierro 56 × 60). Los materiales sueltos (carbón, piedra, mineral) son 3–5 terrones repartidos que llenan el cuadro, con huecos entre ellos. Sin fondo ni suelo; transparente.
- **Proyección.** La misma 3/4 de las entidades: un poco desde arriba, de frente o algo girado, sin perspectiva fuerte. Edificios: se ve el techo y la cara frontal.
- **Luz.** Desde arriba a la izquierda, suave; el lado derecho y abajo más oscuros. Brillos pequeños en metal y aristas.
- **Contorno.** No hay línea dibujada: el borde lo da una oclusión oscura y fina (1 px casi negro, semitransparente) y la sombra propia.
- **Paleta.** Apagada y desaturada: grises verdosos, óxido naranja-marrón, latón apagado, madera ocre. Un solo acento saturado como mucho (el fuego del horno, el amarillo de las rayas, el azul del agua).
- **Material.** Render realista de 3D, gastado: suciedad, óxido en bordes y remaches, golpes. Nada plano ni de dibujo.
- **Tecnologías.** El mismo render en grande: una máquina o una escena de 2–3 piezas que se tocan, centrada y llenando ~240 de 256, vista desde algo más arriba, sin fondo.

Flujo: `art/icons/make.sh` genera con Vertex (`gemini-3-pro-image`) sobre magenta con 4–6 iconos oficiales de referencia, y `art/icons/key.py` quita el magenta, recorta y encaja en 64 o 256.

## Iconos de edificios y contenedores

Mirado comparando el icono de cada edificio oficial con su sprite del mapa (máquinas de ensamblaje 1 y 2, caldera, máquina de vapor, horno de piedra, bomba de agua, planta química, refinería, bomba de petróleo, laboratorio, centrifugadora) y la familia de los cofres. Los mods instalados en el Mac (Story-Missions, informatron, compact-recipe-pins, squeak-through) no traen edificios ni contenedores; de Krastorio 2, Space Exploration, pY, Bob's/Angel's y AAI hablo de memoria, sin mirarlos.

- **El icono es otro render, no el sprite encogido.** La misma máquina, encuadrada de cerca y simplificada: se quitan tuberías, conexiones y piezas pequeñas (la bomba de petróleo pierde su base de tubos; la centrifugadora queda en tres cilindros; la máquina de ensamblaje pierde el interior y lleva encima un emblema de engranajes que dice qué es).
- **Cámara.** La de las entidades, desde algo más arriba y algo más de frente; a veces girada (bomba de agua, laboratorio) si así se lee mejor la forma.
- **Encuadre.** El cuerpo llena el cuadro de lado a lado (56–64 px). Las partes altas se quedan, pero recortadas para no encoger el cuerpo: la chimenea de la caldera y la de la planta química tocan el borde de arriba y no pasan de ahí.
- **Sin suelo ni base.** No hay losa, sombra en el suelo ni terreno. La única excepción es lo que define al edificio (el agua de la bomba de agua).
- **Una pieza protagonista.** El icono enseña lo que hace la máquina (los engranajes, el fuego del horno, el cristal azul de la planta química), no su planta entera.
- **Contenedores.** Todos los cofres comparten forma: la caja vista desde arriba en 3/4, con la tapa y la cara frontal. Se distinguen por el material (madera ocre, hierro oxidado con asa, acero con nervios verticales) y, en los logísticos, por una banda de un solo color saturado. Ninguno usa letras; los de mods (los almacenes de AAI, los cofres de Bob's) siguen la misma regla: misma caja, otro material o una banda de color.
- **Para un contenedor nuestro:** si tiene la caja del cofre de hierro, a 64 px se confunde con él. Hace falta otra silueta (algo que sobresalga por arriba) o un material y un color propios, sin repetir los de otro icono del mod (la carbonera ya es madera con carbón).
