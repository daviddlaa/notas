# Guía de Desarrollo

## Requisitos

- Flutter SDK ^3.9.0 (Dart)
- Android Studio / VS Code con extensiones Flutter
- Dispositivo Android (físico o emulador) para pruebas
- Cuenta de Firebase (para funciones cloud)

---

## Compilar y Ejecutar

```bash
# Entrar al directorio del proyecto
cd notas

# Obtener dependencias
flutter pub get

# Ejecutar en modo debug
flutter run

# Ejecutar en modo release
flutter run --release

# Construir APK
flutter build apk

# Construir App Bundle (Play Store)
flutter build appbundle

# Construir para iOS (requiere macOS)
flutter build ios
```

### Build script

Hay un archivo `build.bat` en la raíz para Windows:

```bash
./build.bat
```

---

## Configuración de Firebase

### 1. Crear proyecto en Firebase Console

1. Ir a [Firebase Console](https://console.firebase.google.com/)
2. Crear nuevo proyecto (o usar existente)
3. Registrar app Android con el package name `com.example.notas` (o el que uses)

### 2. Descargar archivos de configuración

- **Android:** Descargar `google-services.json` y colocarlo en `android/app/`
- **iOS:** Descargar `GoogleService-Info.plist` y agregarlo al proyecto iOS en Xcode

### 3. Habilitar servicios

En Firebase Console → Build:

- **Authentication:**
  - Habilitar "Email/Password"
  - Habilitar "Google" (configurar con SHA-1 de debug/release)

- **Firestore Database:**
  - Crear base de datos en modo de prueba (o producción)
  - Configurar reglas de seguridad

### 4. Reglas de seguridad de Firestore

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /notes/{noteId} {
      allow read, update, delete: if request.auth != null 
        && request.auth.uid == resource.data.userId;
      allow create: if request.auth != null 
        && request.auth.uid == request.resource.data.userId;
    }
  }
}
```

> **Importante:** Estas reglas aseguran que los usuarios solo puedan ver/modificar sus propias notas.

---

## Icono de la App

El icono está configurado en `pubspec.yaml` usando `flutter_launcher_icons`:

```yaml
flutter_launcher_icons:
  android: true
  ios: true
  image_path: "assets/icon.png"
  adaptive_icon_background: "#FFFAF0"
  adaptive_icon_foreground: "assets/icon_foreground.png"
```

### Generar iconos

```bash
# Asegúrate de tener las imágenes en assets/
# icon.png (1024x1024) e icon_foreground.png

flutter pub run flutter_launcher_icons
```

---

## Estructura de Archivos de Documentación

```
notas/docs/
├── index.md                     # Esta guía + descripción general
├── arquitectura.md              # Arquitectura y estructura del proyecto
├── pantallas.md                 # Descripción de pantallas y navegación
├── procedimientos-tecnicos.md   # Sincronización, auth, datos
├── temas-visuales.md            # Colores, UI, animaciones
├── modelo-de-datos.md           # Note, SQLite, Firestore
├── problemas-conocidos.md       # Issues conocidos
└── guia-desarrollo.md           # Esta guía
```

---

## Política de Privacidad para Play Store

El archivo `notas/PRIVACY_POLICY.md` contiene una plantilla. Para publicar en Google Play Store:

1. Actualizar la fecha y datos de contacto
2. Subir a un sitio web o pegar directamente en Google Play Console
3. La app no recopila datos personales (solo almacenamiento local)

---

## Notas de Desarrollo

### Orden de las notas
Las notas se ordenan por `id DESC` (más recientes primero) y los favoritos aparecen al inicio de la lista.

### Navegación
Se usa `Navigator.push()` y `Navigator.pushReplacement()` en lugar de rutas nombradas. No hay sistema de routing (GoRouter, etc.).

### Estado
No hay gestor de estado global. Cada pantalla maneja su estado con `setState()`.

### Archivos no utilizados
- `lib/widgets/note_card.dart` — No se usa en ninguna pantalla

### TODO pendiente
Ver `notas/TODO.md` para tareas pendientes específicas.

---

## Dependencias Completas

Ver `pubspec.yaml` en la raíz del proyecto para la lista completa y versiones.

### Principales
- `sqflite` — Base de datos SQLite
- `firebase_core`, `firebase_auth`, `cloud_firestore` — Firebase
- `google_sign_in` — Google Sign-In
- `share_plus`, `screenshot` — Compartir notas como imagen
- `intl` — Formateo de fechas
- `shared_preferences` — Preferencias de usuario

### Desarrollo
- `flutter_test` — Testing
- `flutter_lints` — Linting
- `flutter_launcher_icons` — Iconos de la app
