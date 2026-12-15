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
