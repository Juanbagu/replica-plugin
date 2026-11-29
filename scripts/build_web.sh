#!/usr/bin/env bash
# Genera la web de GeoFleet y la copia a infra/traccar/web (la sirve Caddy).
# Opcional: GOOGLE_MAPS_WEB_KEY para el mapa en el navegador (clave aparte,
# restringida por HTTP referrer al dominio de la web).
set -e
export PATH="/home/user/toolchains/flutter/bin:/usr/lib/jvm/java-17-openjdk-amd64/bin:$PATH"
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
cd /home/user/replica-plugin/app
flutter build web --release
rm -rf /home/user/replica-plugin/infra/traccar/web
cp -r build/web /home/user/replica-plugin/infra/traccar/web
echo "Web generada en infra/traccar/web"
