# Publicar una versión

Las versiones se publican como releases de GitHub con el APK adjunto. El APK se compila en la máquina del mantenedor porque Android solo deja actualizar una app si el APK nuevo está firmado con la misma clave que el instalado. Un APK compilado en otra máquina obliga a desinstalar la app, y con ella se pierden la memoria de jugadores y la sesión.

## Pasos

1. Elige el número: MAYOR.MENOR.PARCHE. Lo decide el mantenedor. Como guía, una tanda grande de cambios sube la versión menor (1.1.0 a 1.2.0) y los ajustes o añadidos pequeños suben el parche (1.1.0 a 1.1.1).
2. Cambia el número en dos sitios:
   - `app/pubspec.yaml`: `version: 1.2.0+3`. El número tras el `+` sube en 1 con cada release, porque Android lo usa para saber que es una actualización.
   - `app/lib/core/version.dart`: `kAppVersion = '1.2.0'`.
3. En `CHANGELOG.md`, renombra `[Sin publicar]` a `[1.2.0] - AAAA-MM-DD`, abre una sección `[Sin publicar]` vacía encima y añade el enlace de la versión al final del archivo.
4. Comprueba y compila desde `app/`:
   ```bash
   flutter analyze
   flutter test
   flutter build apk --release --split-per-abi
   ```
5. Haz commit en `main`, crea la etiqueta y súbela:
   ```bash
   git tag -a v1.2.0 -m "Juerga 1.2.0"
   git push origin main v1.2.0
   ```
6. Crea la release con el APK de arm64, renombrado con la versión:
   ```bash
   cp app/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk juerga-1.2.0.apk
   gh release create v1.2.0 juerga-1.2.0.apk --title "Juerga 1.2.0" --notes "<resumen de la sección del CHANGELOG>"
   ```

## Flutter detrás de redes lentas

Con un clon superficial de Flutter, cada comando intenta descargar el historial completo de Flutter para comprobar si hay versión nueva. Para evitarlo, pasa `--no-version-check` a los comandos de `flutter`.
