# Arte y sprites

**Decidido (15 dic 2026, Jorge en el hilo de sprites):** sprites con piezas propias, tomando como base hornos, tanques, chimeneas y tuberías de Factorio. Nada de piezas vainilla tal cual ni de imágenes isométricas generadas por IA (ElevenLabs, rechazado: «espantosos»).

## Flujo

1. **Blender** (`art/blender/*.py`, bpy por pip): geometría, cámara y sombra. Cámara ortográfica a 45° y luego estirada ×√2 en vertical = 64 px por casilla, como la vista 3/4 de Factorio; pasada de sombra con shadow catcher.
2. **Vertex AI** (Gemini imagen, en el Mac de Jorge) para repintar o texturas: `gemini-3-pro-image` para piezas finales, `gemini-3.1-flash-image` para iterar. Sin fondo transparente: se pide fondo liso y se recorta con la máscara alfa de Blender (`art/blender/repaint.py`; deja un borde magenta de 1 px que hay que limpiar). Uso de `vertex-gen.sh`: ver el [README](../README.md).
3. Iconos dibujados en código en `art/sprites/` y `art/icons/`.

Los gráficos de Factorio solo se usan como referencia de estilo y escala y **nunca se suben** (`referencias/` está en `.gitignore`).

## Hecho

Lavadero (variante 2 elegida por Jorge), horno de cal redondo, caldera de la Compañía (solo mirando al norte), pozo inundado, bocamina, vagoneta, escombrera, chimenea de hierro, iconos de la radio y de las tecnologías.

## Fallos conocidos

- Vertex convierte el tablón de la escombrera en rocas.
- En el contenedor de los hilos no hay credenciales de Google: el repintado con Vertex se hace en el Mac.

## Estilo de los bocetos de diseño

Para los bocetos jugables en claude.ai: fuentes Archivo y Archivo Narrow; panel de juego oscuro `#16191c` con borde rojo minio `#d9472b`; agua `#2f7fb0`; ruinas en gris con trazo discontinuo y lo vivo en color.
