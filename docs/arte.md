# Arte y sprites

**Decidido (15 dic 2026, Jorge en el hilo de sprites):** sprites con piezas propias, tomando como base hornos, tanques, chimeneas y tuberías de Factorio. Nada de piezas vainilla tal cual ni de imágenes isométricas generadas por IA (ElevenLabs, rechazado: «espantosos»).

## Flujo

1. **Blender** (`art/blender/*.py`, bpy por pip): geometría, cámara y sombra. Cámara ortográfica a 45° y luego estirada ×√2 en vertical = 64 px por casilla, como la vista 3/4 de Factorio; pasada de sombra con shadow catcher.
2. **Vertex AI** (Gemini imagen, en el Mac de Jorge) para repintar o texturas: `gemini-3-pro-image` para piezas finales, `gemini-3.1-flash-image` para iterar. Sin fondo transparente: se pide fondo liso y se recorta con la máscara alfa de Blender (`art/blender/repaint.py`; deja un borde magenta de 1 px que hay que limpiar). Configuración y uso de `vertex-gen.sh`: [más abajo](#vertex-ai).
3. Iconos dibujados en código en `art/sprites/` y `art/icons/`.

Los gráficos de Factorio solo se usan como referencia de estilo y escala y **nunca se suben** (`referencias/` está en `.gitignore`).

## Hecho

Galería de todo lo hecho, con las tomas descartadas y el antes y después: [proceso/arte.md](proceso/arte.md).


Lavadero (variante 2 elegida por Jorge), horno de cal redondo, caldera de la Compañía (solo mirando al norte), pozo inundado, bocamina, vagoneta, escombrera, chimenea de hierro, iconos de la radio y de las tecnologías.

## Fallos conocidos

- Vertex convierte el tablón de la escombrera en rocas.
- En el contenedor de los hilos no hay credenciales de Google: el repintado con Vertex se hace en el Mac.

## Estilo de los bocetos de diseño

Para los bocetos jugables en claude.ai: fuentes Archivo y Archivo Narrow; panel de juego oscuro `#16191c` con borde rojo minio `#d9472b`; agua `#2f7fb0`; ruinas en gris con trazo discontinuo y lo vivo en color.

## Vertex AI

Configuración de la tubería de imágenes (estaba en el README del repo hasta el 17 dic 2026).

- **Proyecto:** `my-gcp-project` (el de `gcloud config`). La API `aiplatform.googleapis.com` está **activada**.
- **Credenciales:** las de aplicación (`gcloud auth application-default print-access-token`) funcionan.
  Las de usuario de `gcloud` (cuenta de trabajo) piden volver a entrar: `gcloud auth login` en la
  terminal antes de usar órdenes `gcloud services …` y similares. El script usa las de aplicación.
- **Cabecera de cuota:** `x-goog-user-project: my-gcp-project` en cada llamada.

### Modelos que responden (probados el 15-12-2026)

| Modelo | Región | Endpoint |
|---|---|---|
| `gemini-3-pro-image` | `global` | `https://aiplatform.googleapis.com/v1/projects/my-gcp-project/locations/global/publishers/google/models/gemini-3-pro-image:generateContent` |
| `gemini-3.1-flash-image` | `global` | igual, con `gemini-3.1-flash-image` |
| `gemini-2.5-flash-image` | `global` | igual, con `gemini-2.5-flash-image` |

Los tres devuelven PNG de 1024 × 1024 con texto solo y también editan a partir de una imagen de
entrada (probado con `gemini-3-pro-image`: `vertex-test/edit-gemini-3-pro-image.png`).
El catálogo de `us-central1` lista además `gemini-3.1-flash-image-preview` y `gemini-3.1-flash-lite-image`.

**Imagen no está disponible** en este proyecto: `imagen-4.0-generate-001`, `imagen-4.0-fast-generate-001`,
`imagen-4.0-ultra-generate-001` e `imagen-3.0-generate-002` responden «Publisher model … was not found
or your project does not have access to it» en `us-central1`, y no aparecen en el catálogo de modelos.

Recomendación: `gemini-3-pro-image` para piezas finales (mejor detalle y obedece mejor a las
referencias), `gemini-3.1-flash-image` para iterar rápido.

Pruebas en `vertex-test/` (prompt: «seamless tileable texture of weathered red industrial brick wall,
top-down flat lighting, no perspective»).

### `vertex-gen.sh`

```bash
./vertex-gen.sh <modelo> "<prompt>" <salida.png> [entrada.png ...]
```

- Con modelos Gemini, las imágenes de entrada sirven para editar o como referencias de estilo (varias).
- Variables: `ASPECT` (`1:1` por defecto), `SIZE` (`1K`, `2K`, `4K`; Gemini 3), `VERTEX_PROJECT`, `VERTEX_LOCATION`.
- Si se pide un modelo `imagen-*`, usa `:predict` en `us-central1` (hoy no responde, ver arriba).

Ejemplos:

```bash
./vertex-gen.sh gemini-3-pro-image "isometric factory boiler, top-down 3/4 view like a factory game" salida.png
./vertex-gen.sh gemini-3-pro-image "same machine but rusted and soot-stained" salida2.png salida.png
SIZE=2K ./vertex-gen.sh gemini-3-pro-image "..." grande.png referencias/boiler/boiler-N-idle.png
```

Gemini no da fondo transparente: para sprites hay que pedir fondo liso (p. ej. magenta `#FF00FF`) y
quitarlo después.

### Referencias de Factorio

Copiadas de
`~/Library/Application Support/Steam/steamapps/common/Factorio/factorio.app/Contents/data/base/graphics/entity/`
a `referencias/` (Factorio 2.0 ya no tiene carpetas `hr-`: estos archivos son la alta resolución).
Solo como referencia de estilo, ángulo y escala; **no se distribuyen con el mod**.

- `stone-furnace/`, `assembling-machine-1/`, `boiler/`, `steam-engine/`, `storage-tank/`,
  `offshore-pump/`, `burner-mining-drill/`, `wooden-chest/`, `iron-chest/`: todos los PNG de la
  entidad salvo los restos (`remnants`), con sombras, luces, fuego y reflejos.
- `pipe/`: `pipe-straight-horizontal.png` y `pipe-straight-horizontal-window.png`.
- `pipe-covers/`: las tapas de las cuatro direcciones y sus sombras.
