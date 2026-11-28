# GeoFleet — app (piloto, MVP)

App Flutter del piloto. Esta primera versión (v0.1) es el **MVP para probar en
tiempo real** con la baliza: login al servidor Traccar + **mapa en vivo** +
lista de equipos + **detalle** (velocidad, GPS/GSM, batería, última señal).

El resto de pantallas del boceto (panel de superusuario, roles/permisos,
instalación, ficha técnica, alertas por baliza, historial, compartir enlace…)
se irán añadiendo sobre esta base, ordenadas.

## Cómo conseguir el APK (sin instalar nada)
Se compila solo en **GitHub Actions**:
1. En el repo → pestaña **Actions** → workflow **"Build Android APK"**.
2. Abre la última ejecución (verde) → sección **Artifacts** → descarga **`geofleet-apk`**.
3. Descomprime y tendrás **`app-release.apk`**. Pásalo al móvil e instálalo
   (permite "instalar de orígenes desconocidos").

> Es un APK firmado con clave de depuración (para pruebas), instalable por
> sideload. Para publicar en Play Store más adelante se firma con clave propia.

## Cómo entrar
- Servidor: `https://demo.traccar.org` (ya viene puesto).
- Usuario/contraseña: los de tu **cuenta de prueba** del demo.
- La sesión se guarda de forma segura en el dispositivo (no se guarda la
  contraseña, solo un token de acceso). HTTPS siempre.

## Compilar en tu ordenador (alternativa, si tienes Flutter)
```bash
cd app
flutter create --platforms=android --org app.geofleet --project-name geofleet .
flutter pub get
flutter build apk --release
# APK en: build/app/outputs/flutter-apk/app-release.apk
```

## Mejoras ya aplicadas (de las quejas de la competencia)
- **No pinta posiciones 0,0** (fallo clásico): si no hay fix GPS, no inventa
  ubicación y avisa "sin señal GPS".
- **Tiempo real** con refresco cada 15 s (evita el retraso de otras apps).
- **Estado claro**: en línea / sin conexión / sin señal GPS por separado.
- **Velocidad en km/h** (la API da nudos) y hora del servidor.
- **Sesión estable** (token seguro) para no desloguearte.
