#!/usr/bin/env bash
set -e
mkdir -p /home/user/toolchains
cd /home/user/toolchains
echo "[1/4] Descargando Flutter 3.24.5..."
curl -sSL -o flutter.tar.xz \
  https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.24.5-stable.tar.xz
echo "[2/4] Extrayendo..."
rm -rf flutter
tar xf flutter.tar.xz
rm -f flutter.tar.xz
git config --global --add safe.directory /home/user/toolchains/flutter || true
export PATH="/home/user/toolchains/flutter/bin:$PATH"
echo "[3/4] flutter --version"
flutter --version
echo "[4/4] precache android"
flutter precache --android --no-ios
echo "OK_FLUTTER_LISTO"
