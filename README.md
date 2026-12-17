# Juerga

Juegos para verdaderos hijos de puta.

Juerga es una app Android de juegos de fiesta para adultos, pensada para jugar en grupo con un solo móvil. Funciona sin internet, en español y en inglés, y lleva la puntuación de toda la noche en un podio común. El humor es negro, ácido y muy adulto: no es para jugar con la familia.

## Descargar

El APK de cada versión está en [Releases](https://github.com/RodrigoGarcia43/juerga/releases). Hay que permitir en el móvil la instalación de apps de origen desconocido. Requiere Android 7 o superior.

## Cómo funciona

- **Sesión:** se eligen los jugadores (hasta 20, con avatar) y el modo de juego. Los nombres quedan guardados para la próxima vez.
- **Modos:** Puntos (sin alcohol, los castigos restan puntos), Bebida (los castigos son tragos) y Mixto (se bebe en los juegos de beber y además se suman puntos).
- **Podio:** cada juego da su propia puntuación, que al terminar se convierte en puntos de sesión según la posición (10, 7, 5, 4, 3, 2, 1 y −2 para el último). Así una partida larga no pesa más que una corta.

## Juegos

| Grupo | Juegos |
|---|---|
| Sin juez | Charadas, Mímica, Papelito, Tabú, 5 segundos, Reflejos, Bomba de tiempo, ¿Quién soy? |
| Pasando el móvil | Impostor escrito, Impostor, Subasta, Rellena el hueco, Duelo de ingenio, Teléfono dibujado, Ranking a ciegas, Las maletas, Confesiones, Mentiroso (dados) |
| Para beber | Copa del rey, La pirámide (con autobús), ¿Quién es más probable?, Yo nunca, Verdad o reto, ¿Qué prefieres?, Paranoia, La botella |

Las reglas de cada juego están dentro de la app, en el botón de ayuda.

## Contribuir

Lo más útil es contar qué pasó en una partida: abre un [issue](https://github.com/RodrigoGarcia43/juerga/issues/new/choose) con la plantilla de feedback. Para proponer contenido o código, lee [CONTRIBUTING.md](CONTRIBUTING.md). La documentación técnica está en [docs/](docs/) y los cambios de cada versión en [CHANGELOG.md](CHANGELOG.md).

## Compilar desde el código

Hace falta Flutter (estable, 3.50 o superior), un JDK 21 y el SDK de Android.

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi
```

El APK para móviles actuales queda en `app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`.

## Licencia

El código es MIT. El contenido escrito es CC BY-NC-SA 4.0 porque incluye cartas adaptadas de Cards Against Humanity. El detalle está en [licenses/README.md](licenses/README.md).

Creada por Rodrigo García Gómez.
