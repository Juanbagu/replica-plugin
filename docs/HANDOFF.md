# Handoff — GeoFleet (para retomar en otra sesión, p. ej. en el portátil)

## Estado
- Última APK: **v0.7** (firmada con el keystore propio). Está en la Release `pilot-latest` de GitHub y en tu carpeta Geofleet (versión anterior).
- Servidor de pruebas: `https://demo.traccar.org` (Traccar 6.17). Baliza AT4 `IMEI 353549092900983`, dispositivo id 102455.
- Clave de Maps: **no está en el repo**. Está en tu carpeta Geofleet (CREDENCIALES-IMPORTANTE.txt). Keystore: también en esa carpeta.

## Hecho
- Login solo https; token de sesión de 7 días (sin contraseña guardada).
- Timeout de 15 s en todas las peticiones; una sola llamada de posiciones.
- "Hoy" en hora de España; tests del cambio de hora (`app/test`, pasan).
- Subusuarios (final/gestor), alertas por baliza, comandos, instalación, geocercas, historial con paradas.

## Pendiente (en orden)
1. Probar la v0.7 en el teléfono real (checklist: login, mapa, timeout con servidor apagado, historial "Hoy", alertas, alta de subusuario).
2. Arreglo de seguridad restante: el selector de servidor del login es editable (valorar fijarlo).
3. Revisión de Security Guidance sobre los cambios (no ha aparecido en la sesión anterior).
4. Web para iPhone: ver sección 14 de `docs/PROYECTO.md`.
5. Lista completa de arreglos: sección 16 de `docs/PROYECTO.md`.

## Cómo compilar
- Solo en un ordenador con Flutter y Android SDK (JDK 17), o en la Release de GitHub.
- Comando: `GOOGLE_MAPS_API_KEY=<tu clave> bash scripts/build_signed.sh` (en `scripts/`).

## Cómo probar en el teléfono desde el portátil
- `adb install -r GeoFleet-v0.7.apk`
- `adb logcat -s flutter` (para ver errores).
