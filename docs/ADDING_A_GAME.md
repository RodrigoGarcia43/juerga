# Añadir un juego

Los juegos más cortos sirven de plantilla: `app/lib/games/bomb.dart` (con contenido, turnos y castigo) y `app/lib/games/prompt_games.dart` (una carta por ronda y quién bebe).

## 1. El contenido

Si el juego necesita texto, crea `app/assets/content/es/<juego>.json` y `app/assets/content/en/<juego>.json` con la misma estructura. Documenta el formato en [CONTENT.md](CONTENT.md). Las carpetas de contenido ya están declaradas en `pubspec.yaml`, no hace falta tocarlo.

Para leerlo:

```dart
final lista = await Content.strings('<juego>', 'prompts');        // {"prompts": [...]}
final cats = await Content.categories('<juego>');                 // {"categories": [{id, name, icon, words}]}
final datos = await Content.load('<juego>');                      // cualquier otra forma
```

## 2. La pantalla

Crea `app/lib/games/<juego>.dart` con un `StatefulWidget`. Lo mínimo:

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'common.dart';

const Strings _s = {
  'es': {'start': 'Empezar'},
  'en': {'start': 'Start'},
};

class MiJuegoGame extends StatefulWidget {
  const MiJuegoGame({super.key});
  @override
  State<MiJuegoGame> createState() => _MiJuegoGameState();
}

class _MiJuegoGameState extends State<MiJuegoGame> {
  static const id = 'mi_juego';
  final raw = <String, num>{};   // puntuación del juego, más alto es mejor

  @override
  Widget build(BuildContext context) {
    return GameShell(
      gameId: id,
      raw: raw,
      body: Center(child: Text(trg(_s, 'start'))),
    );
  }
}
```

Lo que da `common.dart`:

- `sessionPlayers(context)`: los jugadores de la sesión, en orden.
- `award(raw, id, n)` y `penalize(raw, id, n)`: sumar puntos y aplicar un castigo según el modo (ver [ARCHITECTURE.md](ARCHITECTURE.md)). `penalize` devuelve el texto que hay que mostrar ("Bebe 1 trago", "−1 pts" o los dos).
- `context.read<AppState>().draw('<clave>', n)`: índice al azar que no se repite en la sesión.
- `context.read<AppState>().configFor(id)` y `saveConfig(id, mapa)`: recordar la configuración entre partidas.
- Widgets: `PassPhone` (pantalla de "pásale el móvil a X"), `pickPlayers` (elegir uno o varios jugadores), `BigCard`, `ChoiceRow`, `SwitchRow`, `StepperRow`, `CategoryPicker`, `PlayerBadge`, `Pill`.
- `Sfx.play('tick' | 'boom' | 'correct' | 'wrong' | 'go' | 'buzzer' | 'win' | 'flip' | 'coin')` y `Sfx.vibrate()`.
- `finishGame(context, id, raw)` para terminar desde el propio juego. El menú de la barra superior ya lo ofrece.

## 3. El registro

Añade una entrada a `kGames` en `app/lib/games/registry.dart` con el id, el emoji, el grupo (`noJudge`, `passPhone` o `drinking`), el mínimo de jugadores, `drinking: true` si es de beber, nombre, descripción corta y reglas en los dos idiomas, y el constructor. Importa el archivo arriba.

## 4. Comprobar

Desde `app/`:

```bash
flutter analyze
flutter test
```

`test/smoke_test.dart` abre todos los juegos del registro en los dos idiomas, así que el juego nuevo entra en la prueba sin tocar nada. Después pruébalo en el móvil con `flutter run` o instalando el APK.

Añade el juego al README y una línea en la sección `[Sin publicar]` del CHANGELOG.
