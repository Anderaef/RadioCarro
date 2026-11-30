#!/usr/bin/env bash
# Genera MiRadio.apk (Linux, macOS o GitHub Actions).
set -euo pipefail
cd "$(dirname "$0")"

echo "[1/5] Creando la parte de Android..."
flutter create . --platforms=android --org com.anderson --project-name mi_radio

echo "[2/5] Copiando la configuración de la app de inicio..."
cp plataforma_android/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
mkdir -p android/app/src/main/kotlin/com/anderson/mi_radio
cp plataforma_android/MainActivity.kt android/app/src/main/kotlin/com/anderson/mi_radio/MainActivity.kt
cp plataforma_android/OyenteNotificaciones.kt android/app/src/main/kotlin/com/anderson/mi_radio/OyenteNotificaciones.kt
cp -R plataforma_android/res/. android/app/src/main/res/

echo "[3/5] Descargando paquetes..."
flutter pub get

echo "[4/5] Compilando..."
flutter build apk --release

echo "[5/5] Listo."
cp build/app/outputs/flutter-apk/app-release.apk MiRadio.apk
echo "El archivo MiRadio.apk está en $(pwd)"
