# Cómo contribuir

Juerga crece con lo que pasa en las fiestas: cartas que no hicieron gracia, reglas que se discutieron, juegos que alguien quiere añadir. Hay tres formas de aportar.

## Contar lo que pasó en una partida

Es lo más útil y no hace falta saber programar. Abre un issue con la plantilla "Feedback de partida" y cuenta qué juego, qué falló o qué sobró, y qué cambiarías. Si una carta concreta no funcionó, cópiala tal cual.

## Proponer o corregir contenido

Todo el texto de los juegos (palabras, preguntas, cartas, escenarios) está en `app/assets/content/es/` y `app/assets/content/en/`, un JSON por juego. El formato de cada archivo y el tono que buscamos están en [docs/CONTENT.md](docs/CONTENT.md).

- Cada archivo existe en los dos idiomas con la misma estructura. Si añades algo en un idioma, intenta añadir su equivalente en el otro (adaptado, no traducido palabra por palabra).
- Antes de enviar, comprueba que el JSON es válido: `python3 -c "import json; json.load(open('ruta.json'))"`.
- Las cartas cortas funcionan mejor que las largas.

## Cambiar código

La app está en Flutter. La organización del código está en [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) y los pasos para añadir un juego, en [docs/ADDING_A_GAME.md](docs/ADDING_A_GAME.md).

1. Crea una rama desde `main` con un nombre corto (`fix/bomba-sonido`, `game/dos-verdades`).
2. Antes de abrir el pull request, desde `app/`:
   ```bash
   flutter analyze
   flutter test
   ```
   El análisis tiene que salir sin errores ni avisos (las notas informativas no cuentan) y los tests en verde. El CI de GitHub lo vuelve a comprobar en cada pull request.
3. Abre el pull request contra `main` explicando qué cambia y por qué. Si cambia algo que se ve en el juego, una captura ayuda.
4. Si tu cambio va en la siguiente versión, añade una línea en la sección `[Sin publicar]` de [CHANGELOG.md](CHANGELOG.md).

## Versiones

Las versiones siguen el formato MAYOR.MENOR.PARCHE y el número lo decide el mantenedor. Como guía, la versión menor (1.1, 1.2) sube con una tanda grande de cambios y el parche (1.1.1) con ajustes y añadidos pequeños entre fiestas. Cómo se publica una versión está en [docs/RELEASING.md](docs/RELEASING.md).
