#!/usr/bin/env bash
# Compila el APK en este ordenador. Necesita la clave de Google Maps:
#   GOOGLE_MAPS_API_KEY=xxxx bash scripts/build_local.sh
set -e
export PATH="/home/user/toolchains/flutter/bin:/usr/lib/jvm/java-17-openjdk-amd64/bin:$PATH"
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_SDK_ROOT=/home/user/toolchains/android-sdk
cd /home/user/replica-plugin/app

rm -rf /tmp/gfsc
flutter create --platforms=android --org app.geofleet --project-name geofleet /tmp/gfsc >/dev/null
rm -rf android
cp -r /tmp/gfsc/android android

MAN=android/app/src/main/AndroidManifest.xml
grep -q 'android.permission.INTERNET' "$MAN" || sed -i 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application#' "$MAN"
grep -q 'com.google.android.geo.API_KEY' "$MAN" || sed -i "s#</application>#    <meta-data android:name=\"com.google.android.geo.API_KEY\" android:value=\"${GOOGLE_MAPS_API_KEY:-MISSING_KEY}\"/>\n    </application>#" "$MAN"

flutter pub get >/dev/null
flutter build apk --release
echo "APK: $(pwd)/build/app/outputs/flutter-apk/app-release.apk"
