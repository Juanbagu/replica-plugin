#!/usr/bin/env bash
# Compila el APK firmado con el keystore propio e inyecta la clave de Maps.
# La clave NO va en este script: se pasa por entorno:
#   GOOGLE_MAPS_API_KEY=xxxx bash scripts/build_signed.sh
set -e
export PATH="/home/user/toolchains/flutter/bin:/usr/lib/jvm/java-17-openjdk-amd64/bin:$PATH"
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_SDK_ROOT=/home/user/toolchains/android-sdk

KEY="${GOOGLE_MAPS_API_KEY:?Falta GOOGLE_MAPS_API_KEY}"
KS=/home/user/toolchains/geofleet-release.jks
PASS="$(cat /home/user/toolchains/geofleet-keystore-pass.txt)"

cd /home/user/replica-plugin/app
rm -rf /tmp/gfsc
flutter create --platforms=android --org app.geofleet --project-name geofleet /tmp/gfsc >/dev/null
rm -rf android && cp -r /tmp/gfsc/android android

MAN=android/app/src/main/AndroidManifest.xml
grep -q 'android.permission.INTERNET' "$MAN" || sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application#' "$MAN"
grep -q 'allowBackup' "$MAN" || sed -i 's#<application#<application android:allowBackup="false" android:usesCleartextTraffic="false"#' "$MAN"
grep -q 'com.google.android.geo.API_KEY' "$MAN" || sed -i "s#</application>#    <meta-data android:name=\"com.google.android.geo.API_KEY\" android:value=\"${KEY}\"/>\n    </application>#" "$MAN"

flutter pub get >/dev/null
flutter build apk --release

APK=build/app/outputs/flutter-apk/app-release.apk
APKSIGNER="$(ls "$ANDROID_SDK_ROOT"/build-tools/*/apksigner | head -1)"
"$APKSIGNER" sign --ks "$KS" --ks-key-alias geofleet --ks-pass pass:"$PASS" --key-pass pass:"$PASS" "$APK"
echo "=== firma del APK ==="
"$APKSIGNER" verify --print-certs "$APK" | grep -iE "SHA-1|signer" | head -3
echo "APK_OK: $(pwd)/$APK"
