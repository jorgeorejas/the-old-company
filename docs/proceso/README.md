# Proceso de creación

Cómo se está haciendo The Old Company: quién decide qué, qué se probó y qué se tiró, cómo se hace el arte y cómo se prueba el juego. El resto de `docs/` cuenta **qué** es el juego; esta carpeta cuenta **cómo** se ha llegado ahí.

**Decidido (17 dic 2026, Jorge):** «en el repo, en README y docs, vayamos documentando y generando materiales del proceso de creación, artwork, marketing y demás».

| Página | Qué cubre | Cómo se mantiene |
| --- | --- | --- |
| [diario.md](diario.md) | Diario de creación por días e hitos, desde el primer commit: decisiones, PR, capturas, lo que se tiró y cifras | Una entrada por PR |
| [arte.md](arte.md) | Making-of del arte: los sprites e iconos que lleva el mod, maquetas, tomas, opciones descartadas, antes y después | Se actualiza con cada cambio de arte; las hojas salen de `python3 art/proceso/hojas.py` |
| [pruebas-a-ciegas.md](pruebas-a-ciegas.md) | Pruebas con jugadores IA a ciegas: método, reglas de honradez, resultados de cada ronda y límites | Una sección por ronda |
| [../../marketing/](../../marketing/README.md) | Kit de marketing: key art, banner, miniatura, textos para el portal, FAQ, posts y tráiler, en inglés y en español | Una línea en el changelog por versión; los textos, cuando cambie lo que cuentan |

<table>
<tr>
<td width="33%" valign="top"><a href="diario.md"><img src="../../art/docs/valle-evolucion.png" width="260" alt="El Valle en tres pasos"></a><br><b><a href="diario.md">Diario</a></b><br><i>El Valle en tres pasos: río dibujado (v0.7.4), islas y Nauvis, semilla 8960000 (v0.8.0)</i></td>
<td width="33%" valign="top"><a href="arte.md"><img src="../../art/proceso/washery-variants.png" width="260" alt="Lavadero: dos maquetas y seis tomas"></a><br><b><a href="arte.md">Arte</a></b><br><i>Lavadero: dos maquetas de Blender y seis tomas de Vertex; en rojo, las que entraron en el mod (v0.3.1 y v0.5.0)</i></td>
<td width="33%" valign="top"><a href="pruebas-a-ciegas.md"><img src="../../art/screens/act2-close/act2-end-goals.png" width="260" alt="Metas del acto II completas"></a><br><b><a href="pruebas-a-ciegas.md">Pruebas a ciegas</a></b><br><i>Fin del acto II: «Act II · all 9 done» y Morwen sobre la línea de Emsbach, v0.9.9</i></td>
</tr>
</table>

## Reglas

- **Solo hechos.** Cada dato sale del repo, del historial de git, de los PR o de las páginas de `docs/`; las citas de Jorge, de lo que ya está apuntado. Si algo no se sabe, se dice.
- **Imágenes nuestras.** Capturas de la partida (`art/screens/`), nuestros sprites y hojas compuestas con Pillow. Nada de imágenes generadas por IA para el material de proceso ni de promoción: Jorge rechazó las isométricas por IA («espantosos», [arte.md](../arte.md)). Los gráficos de Factorio nunca se suben.
- **Enlaces relativos** a archivos del repo, para que las imágenes se vean en GitHub.
- **Las capturas de un PR** van en `art/screens/<tema>/` y se enlazan desde su entrada del diario.

## Cómo añadir una entrada al diario

En el PR, bajo el día que toque en [diario.md](diario.md) (`## 17 dic: …`), un apartado `###` con el título del hito: qué se hizo y por qué, qué decidió Jorge y dónde, qué quedó como apuesta, el número de PR y una o dos capturas con su pie. Si algo se tira, una fila en «Lo que se tiró». Si cambia una cifra de «Cifras», se pone al día.
