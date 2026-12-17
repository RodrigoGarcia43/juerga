# Arquitectura

La app es un proyecto Flutter en `app/`, sin servidor ni conexión a internet. Todo el estado vive en el móvil.

## Carpetas

```
app/
├── lib/
│   ├── main.dart            arranque: carga el estado y abre la pantalla de inicio
│   ├── core/                lógica común, sin pantallas
│   │   ├── app_state.dart   estado global (ajustes, memoria, sesión, mazos sin repetir)
│   │   ├── models.dart      Player, SavedPlayer, Session, GameRecord, PlayMode
│   │   ├── scoring.dart     conversión de puntuación de un juego a puntos de sesión
│   │   ├── content.dart     carga de los JSON de assets/content/<idioma>/
│   │   ├── l10n.dart        textos comunes en español e inglés
│   │   ├── sfx.dart         efectos de sonido y vibración
│   │   ├── theme.dart       colores y tipografía
│   │   └── version.dart     número de versión que se muestra en Ajustes
│   ├── ui/                  pantallas generales (inicio, sesión, podio, memoria, ajustes)
│   └── games/               un archivo por juego, más el registro y utilidades comunes
├── assets/
│   ├── content/es|en/       el texto de los juegos, un JSON por juego
│   ├── avatars/             30 avatares (a01.png … a30.png)
│   ├── drawings/            dibujos de ejemplo del Teléfono dibujado e index.json
│   ├── sounds/              efectos .wav
│   └── fonts/               Lilita One
└── test/smoke_test.dart     abre cada juego en los dos idiomas y comprueba que no falla
```

## Estado y persistencia

`AppState` (en `core/app_state.dart`) es un `ChangeNotifier` que se inyecta con `provider` y se guarda en `shared_preferences` como JSON. Guarda cuatro cosas:

- **Ajustes:** idioma, sonido, inversión de la inclinación en charadas y modo por defecto.
- **Memoria de jugadores:** los nombres y avatares que se reutilizan entre sesiones. Un jugador con nombre propio se guarda solo; borrar de la memoria se hace en su pantalla.
- **Sesión en curso:** jugadores, puntos, historial de juegos y las cartas ya usadas. Se guarda en cada cambio, así que sobrevive a cerrar la app.
- **Configuración de cada juego:** lo último que se eligió (categorías, tiempos, modos), por `gameId`.

## Mazos sin repetir

`AppState.draw(clave, n)` devuelve un índice al azar entre 0 y n que no haya salido en la sesión para esa clave, y cuando se agotan todos vuelve a empezar. `drawFromCategories` hace lo mismo repartiendo entre varias categorías a la vez. Los usados se guardan en la sesión, por eso una carta no se repite en toda la noche aunque se cambie de juego y se vuelva.

## Puntuación

Cada juego lleva su propia puntuación cruda en un `Map<String, num>` (id de jugador a puntos), donde más alto es mejor. Los juegos usan dos funciones de `games/common.dart`:

- `award(raw, id, n)` suma puntos.
- `penalize(raw, id, n)` aplica un castigo según el modo: en Puntos resta, en Bebida solo dice cuántos tragos, en Mixto hace las dos cosas. Devuelve el texto que hay que mostrar.

Al terminar un juego, `GameResultsScreen` ordena a los jugadores y `rankPoints` (en `core/scoring.dart`) da los puntos de sesión por posición: 10, 7, 5, 4, 3, 2, 1, 0 y −2 para el último si hay 4 jugadores o más. Los empates se reparten la media. Si todos empatan, nadie suma. En modo Bebida los juegos de beber no dan puntos.

## Juegos

`games/registry.dart` tiene la lista `kGames`: id, emoji, grupo, mínimo de jugadores, si es de beber, nombre, descripción y reglas en los dos idiomas, y el constructor de la pantalla. La pantalla de sesión se dibuja a partir de esa lista.

Cada juego es un `StatefulWidget` envuelto en `GameShell`, que pone la barra superior con las reglas, el marcador del juego y el menú para terminar o salir. Los textos propios de cada juego van en una tabla `_s` dentro de su archivo y se leen con `trg(_s, 'clave')`. Los comunes están en `core/l10n.dart` y se leen con `tr('clave')`.

Algunos juegos comparten motor:

- `word_turn.dart`: turnos con tiempo para Charadas, Mímica y Tabú (configuración, equipos, resumen del turno).
- `prompt_games.dart`: ¿Quién es más probable?, Yo nunca y ¿Qué prefieres?
- `cards.dart`: la baraja francesa de Copa del rey y La pirámide.

## Idiomas

El idioma se elige en Ajustes. Al cambiarlo se reconstruye toda la app. El contenido se carga de `assets/content/<idioma>/`, así que cada JSON tiene que existir en los dos idiomas con la misma estructura y los mismos `id` de categoría.

## Compilación en redes con restricciones

Desde algunas redes los servidores de Google rechazan las conexiones por IPv4. `app/android/gradle.properties` fuerza IPv6 en Gradle (`java.net.preferIPv6Addresses`). Si `sdkmanager` falla al descargar, exporta `JAVA_TOOL_OPTIONS=-Djava.net.preferIPv6Addresses=true` antes de ejecutarlo.
