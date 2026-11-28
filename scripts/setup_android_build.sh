#!/usr/bin/env bash
set -e
export PATH="/home/user/toolchains/flutter/bin:$PATH"
SDK=/home/user/toolchains/android-sdk
export ANDROID_SDK_ROOT="$SDK"
export ANDROID_HOME="$SDK"

echo "=== java ==="; java -version 2>&1 | head -1

echo "[1/6] cmdline-tools de Android..."
mkdir -p "$SDK/cmdline-tools"
cd /tmp
curl -sSLo cmdtools.zip https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
rm -rf "$SDK/cmdline-tools/latest" /tmp/cmdline-tools
unzip -q -o cmdtools.zip -d /tmp
mv /tmp/cmdline-tools "$SDK/cmdline-tools/latest"
SDKM="$SDK/cmdline-tools/latest/bin/sdkmanager"

echo "[2/6] Aceptando licencias..."
yes | "$SDKM" --sdk_root="$SDK" --licenses >/dev/null 2>&1 || true

echo "[3/6] Instalando platform-tools, android-34, build-tools..."
"$SDKM" --sdk_root="$SDK" "platform-tools" "platforms;android-34" "build-tools;34.0.0" >/dev/null

echo "[4/6] flutter config android-sdk..."
flutter config --android-sdk "$SDK" --no-analytics >/dev/null
flutter doctor -v 2>&1 | grep -A3 -i "android toolchain" || true

echo "[5/6] Generando android/ y preparando app..."
rm -rf /tmp/gfscaffold
flutter create --platforms=android --org app.geofleet --project-name geofleet /tmp/gfscaffold >/dev/null
rm -rf /home/user/replica-plugin/app/android
cp -r /tmp/gfscaffold/android /home/user/replica-plugin/app/android
MAN=/home/user/replica-plugin/app/android/app/src/main/AndroidManifest.xml
grep -q 'android.permission.INTERNET' "$MAN" || sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <application#' "$MAN"

echo "[6/6] Compilando APK release..."
cd /home/user/replica-plugin/app
flutter pub get >/dev/null
flutter build apk --release
ls -la build/app/outputs/flutter-apk/app-release.apk
echo "OK_APK_LOCAL"
