#!/bin/bash
# ============================================================
# SETUP ANDROID — Notas (Mis Apuntes)
# ============================================================
# Este script configura el proyecto Android regenerado con
# `flutter create` para que funcione con Firebase y mobile_scanner.
#
# USO:
#   1. Ir a la consola de Firebase y descargar google-services.json
#      - https://console.firebase.google.com/
#      - Crear/abrir proyecto
#      - Agregar app Android con package: com.abacosoluciones.notas
#      - Descargar google-services.json
#
#   2. Colocar google-services.json en:
#      notas/android/app/google-services.json
#
#   3. Ejecutar este script:
#      cd notas && bash setup_android.sh
#
#   4. Construir APK:
#      flutter build apk
# ============================================================

echo "==================================="
echo " Verificando configuración Android..."
echo "==================================="

# 1. Verificar google-services.json
if [ ! -f "android/app/google-services.json" ]; then
  echo ""
  echo "❌ FALTA: android/app/google-services.json"
  echo ""
  echo "   Ve a Firebase Console → Project Settings → General"
  echo "   → Your apps → Download google-services.json"
  echo ""
  echo "   y colócalo en: $(pwd)/android/app/google-services.json"
  echo ""
  echo "   ⚠️  Es OBLIGATORIO para que Firebase funcione."
  echo "      Sin este archivo, la app arrancará SIN cloud sync."
  echo ""
else
  echo "✅ google-services.json encontrado"
fi

# 2. Verificar permisos Android
MANIFEST="android/app/src/main/AndroidManifest.xml"
if [ -f "$MANIFEST" ]; then
  if grep -q "CAMERA" "$MANIFEST"; then
    echo "✅ Permiso CAMERA presente en AndroidManifest.xml"
  else
    echo "⚠️  Agregando permiso CAMERA al AndroidManifest.xml..."
    # Insertar permiso después de ACCESS_NETWORK_STATE
    sed -i 's|<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>|&\n    <uses-permission android:name="android.permission.CAMERA"/>|' "$MANIFEST"
    echo "✅ Permiso CAMERA agregado"
  fi
fi

# 3. Verificar Kotlin version (mobile_scanner requiere >= 1.9.x)
SETTINGS="android/settings.gradle.kts"
if [ -f "$SETTINGS" ]; then
  KOTLIN_VER=$(grep "org.jetbrains.kotlin.android" "$SETTINGS" | grep -oP 'version "\K[^"]+')
  if [ -n "$KOTLIN_VER" ]; then
    echo "✅ Kotlin version: $KOTLIN_VER"
  else
    echo "⚠️  Kotlin plugin no encontrado en settings.gradle.kts"
  fi
fi

# 4. Verificar minSdkVersion (mobile_scanner requiere >= 21)
BUILD_APP="android/app/build.gradle.kts"
if [ -f "$BUILD_APP" ]; then
  if grep -q "minSdk" "$BUILD_APP"; then
    echo "✅ minSdk configurado en app/build.gradle.kts"
  fi
fi

# 5. Verificar que todas las dependencias estén actualizadas
echo ""
echo "==================================="
echo " Ejecutando flutter pub get..."
echo "==================================="
flutter pub get

echo ""
echo "==================================="
echo " Generando iconos de la app..."
echo "==================================="
dart run flutter_launcher_icons

echo ""
echo "==================================="
echo " ✅ SETUP COMPLETADO"
echo "==================================="
echo ""
echo "Próximos pasos:"
echo "  1. Si falta google-services.json, descárgalo de Firebase Console"
echo "  2. flutter build apk"
echo "  3. Instala el APK en tu teléfono"
echo ""
