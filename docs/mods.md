# Mods externos para el paquete de mods

**Decidido (16 dic 2026, Jorge en tarjeta):** «solo el pack ligero».

- Comparativa original: [Mods existentes para el paquete de mods de The Old Company](https://claude.ai/artifact/37V8WY2mWzwwSKnf6Gq99d)
- Prueba en partida de Abandoned Ruins y Cargo Ships, con capturas: [mods-prueba.md](mods-prueba.md)

Jorge propuso no hacerlo todo nosotros. Conclusión: lo central (ruinas-acertijo, radio, pueblos, llaves del árbol, ruinas de señales) no lo cubre ningún mod; merecen la pena bibliotecas y piezas de interfaz que ya funcionan en 2.1 y no tocan recetas ni tecnologías.

## El paquete de mods

| Mod | Dependencia | Para qué |
| --- | --- | --- |
| [flib](https://mods.factorio.com/mod/flib) (MIT) | Obligatoria, cuando se refactorice la GUI | Ventana de radio, historial, Ledger |
| [Informatron](https://mods.factorio.com/mod/informatron) | Opcional | The Company Ledger y placas de récords. Jorge ya lo tiene |
| [Better Victory Screen](https://mods.factorio.com/mod/better-victory-screen) (MIT) | Opcional | Los dos finales y las estadísticas de récords |

**Sin Alien Biomes:** terreno de Nauvis del juego base. (La apuesta era probarlo antes de guardar el mapa; Jorge eligió no usarlo.)

**Pendiente:** añadir cada dependencia a `info.json` cuando el código la use. Hoy `info.json` solo pide `base` y, opcional, `space-age`.

## Descartados

- Ruinas (Abandoned Ruins): ruinas al azar con botín; las nuestras son acertijos fijos.
- Pueblos: Research Towns sustituye los laboratorios (buena referencia, MIT); Tycoon 2 solo está para 2.0.
- Comida (Baketorio, Food Industry): mods que rehacen el juego entero; hacen falta 2 recetas, las hacemos nosotros.
- Misiones y diálogos (Quest Book, Dialogue box): sin interfaz para historias propias o abandonados. Quest Book se puede instalar a la vez: The Old Company no hace nada fuera de su escenario, pero Quest Book probablemente se activa dentro de él.
- Mapas de islas: ya decidido el terreno de Nauvis con mapa guardado.
- Story Missions: 2.0 e incompatible con Space Age; solo referencia.
- Dectorio 2.1 (fork, GPLv3): nuestro arte ya cubre las ruinas.
- **Idea para el acto III:** Cargo Ships (GPLv3, 2.1) para el puerto de Saint Orrin; los barcos romperían el mar como barrera del acto I.

| | | |
| --- | --- | --- |
| <img src="../art/screens/mods-trial/ruins-turbo-furnaces.png" width="260" alt="Ruina de Abandoned Ruins con hornos eléctricos"> | <img src="../art/screens/mods-trial/ruins-turrets.png" width="260" alt="Ruina de Abandoned Ruins con torretas"> | <img src="../art/screens/mods-trial/ships-port-client.png" width="260" alt="Barco de Cargo Ships en el mar"> |
| _Abandoned Ruins: hornos eléctricos y cintas turbo, fuera de época para el acto I (v0.9.0)._ | _Abandoned Ruins: dos torretas enemigas (las cajas amarillas; el dibujo sin ventana no pinta torretas) (v0.9.0)._ | _Cargo Ships: un barco en su vía de agua (v0.9.0)._ |

Más capturas y detalles en [mods-prueba.md](mods-prueba.md).

## Reglas

- Un paquete de mods es un mod que declara dependencias; la licencia solo importa si copiamos código o gráficos (MIT y Apache, con crédito; GPLv3 contagia; Limited Distribution no se puede copiar).
- Cualquier mod que añada recetas o tecnologías puede saltarse las llaves del árbol: más adelante se pueden marcar incompatibles (`! mod`).
- Factorio 2.1 no carga mods marcados 2.0.

## Desarrollo

[factorio-test](https://mods.factorio.com/mod/factorio-test) (MIT, 2.1) usa el modo de pruebas nativo (`--test-scenario`): evaluar junto a nuestro e2e por RCON; no va en el paquete de mods.
