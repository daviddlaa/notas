<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter&logoColor=white">
  <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter&logoColor=white">
  <img alt="Flutter 3.9+" src="https://img.shields.io/badge/Flutter-3.9+-02569B?logo=flutter&logoColor=white">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Dart-3.9+-0175C2?logo=dart&logoColor=white">
  <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Dart-3.9+-0175C2?logo=dart&logoColor=white">
  <img alt="Dart 3.9+" src="https://img.shields.io/badge/Dart-3.9+-0175C2?logo=dart&logoColor=white">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white">
  <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white">
  <img alt="Android" src="https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/iOS-000000?logo=apple&logoColor=white">
  <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/iOS-000000?logo=apple&logoColor=white">
  <img alt="iOS" src="https://img.shields.io/badge/iOS-000000?logo=apple&logoColor=white">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://img.shields.io/badge/License-MIT-yellow">
  <source media="(prefers-color-scheme: light)" srcset="https://img.shields.io/badge/License-MIT-yellow">
  <img alt="MIT License" src="https://img.shields.io/badge/License-MIT-yellow">
</picture>

<br>

<p align="center">
  <img src="assets/icon.png" alt="Notas App Icon" width="120" height="120">
</p>

<h1 align="center">📝 Mis Apuntes (Notas)</h1>

<p align="center">
  <strong>Aplicación móvil de notas con experiencia moderna, Material Design 3, sincronización en la nube y un innovador reproductor de texto tipo marquesina.</strong>
</p>

<p align="center">
  Crea, lee, comparte y reproduce tus apuntes de forma fluida. Funciona offline, sincroniza cuando hay conexión y te permite compartir notas como imágenes o códigos QR.
</p>

---

## 📋 Tabla de Contenidos

- [Filosofía del Proyecto](#-filosofía-del-proyecto)
- [✨ Características](#-características)
- [🏗️ Arquitectura](#️-arquitectura)
  - [Estructura de carpetas](#estructura-de-carpetas)
  - [Patrón de capas](#patrón-de-capas)
  - [Flujo de datos](#flujo-de-datos)
  - [Gestión de estado](#gestión-de-estado)
- [🗺️ Rutas y Navegación](#️-rutas-y-navegación)
  - [Diagrama de navegación](#diagrama-de-navegación)
  - [Pantallas en detalle](#pantallas-en-detalle)
  - [Flujo de texto compartido](#flujo-de-texto-compartido)
- [🔌 APIs y Servicios](#-apis-y-servicios)
  - [Servicios locales](#servicios-locales)
  - [Servicios en la nube](#servicios-en-la-nube)
  - [Utilidades](#utilidades)
- [💾 Modelo de Datos](#-modelo-de-datos)
  - [Modelo Note](#modelo-note)
  - [Modelo ImportedNote](#modelo-importednote)
  - [Esquema SQLite](#esquema-sqlite)
  - [Colección Firestore](#colección-firestore)
- [🖥️ Interfaz de Usuario](#️-interfaz-de-usuario)
  - [Sistema de temas](#sistema-de-temas)
  - [Componentes visuales](#componentes-visuales)
  - [Animaciones](#animaciones)
- [🛠️ Tecnologías](#️-tecnologías)
  - [Dependencias principales](#dependencias-principales)
  - [Stack completo](#stack-completo)
- [🚀 Cómo Empezar](#-cómo-empezar)
  - [Requisitos](#requisitos)
  - [Instalación](#instalación)
  - [Configuración de Firebase](#configuración-de-firebase)
- [📚 Documentación Adicional](#-documentación-adicional)
- [🧪 Testing](#-testing)
- [🤝 Contribuir](#-contribuir)
- [📄 Licencia](#-licencia)

---

## 🎯 Filosofía del Proyecto

### Principios rectores

| Principio | Descripción |
|---|---|
| **Offline-first** | La app funciona completamente sin conexión. SQLite es la fuente de verdad. Firebase es una capa de sincronización opcional, nunca un requisito. |
| **Velocidad sobre todo** | El guardado es instantáneo. El usuario nunca espera por Firebase — la sincronización en la nube ocurre en segundo plano sin bloquear la UI. |
| **Simplicidad deliberada** | Sin gestores de estado complejos (no Provider, Riverpod ni Bloc). Cada pantalla es un `StatefulWidget` con `setState()`. Suficiente para el propósito. |
| **UX con personalidad** | Cada interacción tiene micro-animaciones, retroalimentación háptica y transiciones suaves. La app se siente viva, no como un formulario. |
| **Privacidad por defecto** | Tus notas son tuyas. Los datos se almacenan localmente. La sincronización a la nube es opcional y transparente. |
| **Resiliencia** | Si Firebase no está disponible, la app funciona igual. Si hay notas sin sincronizar, se suben automáticamente cuando hay conexión. |

### ¿Por qué Flutter?

Elegimos Flutter porque nos permite tener una única base de código para Android e iOS, con renders a 60fps, animaciones nativas y un ecosistema de paquetes maduro. Material Design 3 (Material You) nos da un sistema de temas flexible que se adapta a la identidad visual de cada usuario.

---

## ✨ Características

### ✅ Implementado

- **📝 Creación y edición de notas** con título auto-numerado (`NOTA001`, `NOTA002`, ...)
- **🔍 Búsqueda en tiempo real** sobre título y contenido (filtro client-side)
- **📌 Anclar notas favoritas** (sistema de "pinned" con toggle)
- **🎨 8 temas de color** con Material Design 3 y persistencia en `SharedPreferences`
- **🔐 Autenticación por email/contraseña y Google Sign-In**
- **☁️ Sincronización offline-first con Firebase Firestore**
- **📤 Compartir notas como imagen PNG** (captura de pantalla + share_plus)
- **🎬 Note Player** — reproductor tipo marquesina horizontal a pantalla completa
- **📋 Pegar texto desde el portapapeles** con historial de deshacer (hasta 5 estados)
- **📱 Recepción de texto compartido** desde otras aplicaciones (Share Intent)
- **📷 Compartir notas vía código QR** y escanear QR para importar
- **🔍 Detección de duplicados** por hash SHA-256 del contenido
- **🔄 Scroll persistente** en la pantalla principal
- **🗑️ Swipe-to-delete** con confirmación
- **🎬 Animaciones de entrada** (bounce, escalonadas, fade)
- **📱 Compatible con Android e iOS**

### 🔄 En progreso / Planificado

- [ ] Modo oscuro (Brightness.dark)
- [ ] Indicador visual de estado de sincronización (`synced` / `pending` / `local`)
- [ ] Paginación y lazy loading para muchas notas (>100)
- [ ] Tamaño de letra persistente entre sesiones
- [ ] Merge de conflictos de sincronización (comparar `updatedAt`)
- [ ] Búsqueda con índices compuestos en Firestore
- [ ] Tests automatizados (unitarios + widget)
- [ ] Notificaciones push
- [ ] Soporte para Markdown ligero
- [ ] Etiquetas / categorías para organizar notas

---

## 🏗️ Arquitectura

### Estructura de carpetas

```
notas/
├── lib/
│   ├── main.dart                        # Punto de entrada de la app
│   ├── database/
│   │   └── database_helper.dart         # Gestión SQLite local (singleton)
│   ├── models/
│   │   ├── note.dart                    # Modelo Note (toMap, fromMap, Firestore)
│   │   └── imported_note.dart           # Modelo ImportedNote (historial QR)
│   ├── screens/
│   │   ├── login_page.dart              # Inicio de sesión (email + Google)
│   │   ├── home_page.dart               # Pantalla principal con lista de notas
│   │   ├── note_editor_page.dart        # Editor de notas (crear/editar)
│   │   ├── note_reader_page.dart        # Visor de nota a pantalla completa
│   │   ├── note_player_page.dart        # Reproductor marquesina horizontal
│   │   ├── qr_scanner_page.dart         # Escáner de código QR
│   │   └── share_dialog_page.dart       # Diálogo para texto compartido
│   ├── services/
│   │   ├── auth_service.dart            # Autenticación (Firebase Auth + Google)
│   │   ├── firestore_service.dart       # CRUD contra Firestore
│   │   ├── storage_service.dart         # Orquestador SQLite ↔ Firebase
│   │   └── qr_utils.dart                # Utilidades para códigos QR
│   ├── theme/
│   │   └── app_theme.dart               # Temas de color (Material Design 3)
│   └── widgets/
│       └── sweet_alert.dart             # Alertas estilo iOS (no usada actualmente)
├── docs/                                # Documentación detallada
│   ├── index.md
│   ├── arquitectura.md
│   ├── pantallas.md
│   ├── procedimientos-tecnicos.md
│   ├── temas-visuales.md
│   ├── modelo-de-datos.md
│   ├── problemas-conocidos.md
│   └── guia-desarrollo.md
├── assets/
│   ├── icon.png                         # Icono de la app (1024x1024)
│   └── icon_foreground.png              # Foreground para icono adaptativo
├── pubspec.yaml                         # Dependencias y configuración
├── build.bat                            # Script de build para Windows
├── create_icon.js                       # Script para generar iconos
├── PRIVACY_POLICY.md                    # Política de privacidad (Play Store)
└── README.md                            # Este archivo
```

### Patrón de capas

La app sigue una **arquitectura por capas de servicio** sin gestor de estado global:

```
┌─────────────────────────────────────────────────────────────────┐
│                       UI LAYER                                   │
│  Pantallas (StatefulWidgets) + Widgets                           │
│  Estado local con setState()                                     │
├─────────────────────────────────────────────────────────────────┤
│                     SERVICE LAYER                                │
│  ┌──────────────┐  ┌───────────────┐  ┌────────────────────┐    │
│  │ AuthService   │  │ StorageService│  │ FirestoreService   │    │
│  │ (FirebaseAuth │  │ (Orquestador) │  │ (Cloud Firestore)  │    │
│  │ + GoogleSign) │  │               │  │                    │    │
│  └──────────────┘  └───────┬───────┘  └────────────────────┘    │
│                            │                                     │
├────────────────────────────┼────────────────────────────────────┤
│                   DATA LAYER│                                    │
│              ┌──────────────▼──────────────┐                     │
│              │    DatabaseHelper            │                     │
│              │    (SQLite via sqflite)      │                     │
│              │    Singleton con migraciones  │                     │
│              └───────────────────────────────┘                     │
├─────────────────────────────────────────────────────────────────┤
│                       MODELS                                     │
│               ┌──────────┐ ┌──────────────┐                     │
│               │   Note   │ │ ImportedNote │                     │
│               └──────────┘ └──────────────┘                     │
└─────────────────────────────────────────────────────────────────┘
```

#### 1. UI Layer (`screens/`, `widgets/`)
- StatefulWidgets con estado local (`setState()`)
- Sin gestor de estado global — cada pantalla es autosuficiente
- Comunicación entre pantallas vía `Navigator.push()` con resultados

#### 2. Service Layer (`services/`)
- **`AuthService`**: Wrapper sobre FirebaseAuth + GoogleSignIn. Verifica disponibilidad de Firebase antes de cualquier operación. Expone `currentUser`, `authStateChanges` stream y métodos `signInWithGoogle()`, `signInWithEmail()`, `signUpWithEmail()`, `signOut()`.
- **`StorageService`**: Orquestador principal. Coordina las operaciones entre SQLite (local) y Firestore (nube). Implementa el patrón offline-first: escribe en SQLite primero (instantáneo), sincroniza con Firebase en segundo plano.
- **`FirestoreService`**: CRUD directo contra Cloud Firestore. Maneja notas y notas importadas. Incluye ordenamiento client-side para evitar índices compuestos.

#### 3. Data Layer (`database/`)
- **`DatabaseHelper`**: Singleton que maneja SQLite con sqflite. Incluye migraciones de esquema (versiones 1→4), operaciones CRUD para notas e imported_notes, y búsqueda por título/contenido.

#### 4. Models (`models/`)
- **`Note`**: Modelo principal con métodos de serialización: `toMap()` (SQLite), `fromMap()`, `toFirestoreMap()`, `fromFirestoreMap()`, `copyWith()`. Campos: id, title, content, createdAt, updatedAt, userId, firestoreId, syncStatus, isPinned, contentHash.
- **`ImportedNote`**: Modelo para el historial de importaciones vía QR. Campos: id, contentHash, title, sourceUserId, importedByUserId, createdNoteId, importedAt, syncStatus, firestoreId.

### Flujo de datos

#### Guardado de nota

```
Usuario escribe → NoteEditorPage
                       │
                       ▼
              StorageService.addNote(noteWithUser)
                       │
               ┌───────┴────────┐
               ▼                 ▼
          SQLite.insert()    Firebase (background)
          (instantáneo)      _syncNoteToCloudBackground()
               │                 │
               ▼                 ▼
          Nota guardada      firestoreId recibido
          con id local       → SQLite.update(firestoreId, 'synced')
```

#### Sincronización al iniciar sesión

```
LoginPage → HomePage.initState()
                   │
           ┌───────┴────────┐
           ▼                 ▼
    syncPendingNotes()    syncFromCloud()
    (subir pendientes)    (descargar cloud)
           │                 │
           ▼                 ▼
    Notas locales →     Limpiar notas locales
    Firebase            del usuario actual
                        ↓
                    Reinsertar desde cloud
                        ↓
                    Recargar UI
```

#### Importación vía QR

```
QrScannerPage → onDetect(barcode)
                      │
                     decodeNote(rawValue)
                      │
              ┌───────┴────────┐
              ▼                 ▼
        findExistingByHash()   Importar
        (evitar duplicado)     → StorageService.importNoteFromQr()
              │                    │
              ▼                    ▼
        Mostrar diálogo      Crear Note + ImportedNote
        "¿Importar           En SQLite + Firebase (background)
         duplicado?"         → Navigator.pop(context, savedNote)
```

### Gestión de estado

| Aspecto | Estrategia |
|---|---|
| Estado de pantallas | `StatefulWidget` + `setState()` |
| Preferencias de color | `SharedPreferences` (clave `colorIndex`) |
| Tema global | `ValueNotifier<int>` + `AppTheme.currentColorIndex` |
| Autenticación | `FirebaseAuth.authStateChanges()` stream |
| Scroll persistence | Variable `_scrollPosition` con `jumpTo()` al restaurar |
| No se usa | Provider, Riverpod, Bloc, GetX, Redux |

---

## 🗺️ Rutas y Navegación

La app no usa un sistema de rutas nombradas (GoRouter, Navigator 2.0). En su lugar, usa `Navigator.push()` y `Navigator.pushReplacement()` directamente desde cada pantalla.

### Diagrama de navegación

```
LoginPage
    │
    ▼  (autenticación exitosa)
HomePage
    │
    ├──→ NoteReaderPage  (tap en nota)
    │       │
    │       ├──→ NoteEditorPage  (botón "Editar")
    │       │       └──→ NoteReaderPage  (al guardar, pop with result)
    │       │
    │       └──→ NotePlayerPage  (botón "Reproducir")
    │               └──→ [vuelve a NoteReaderPage al cerrar]
    │
    ├──→ NoteEditorPage  (FAB "+ Nueva")
    │       └──→ NoteReaderPage  (al guardar)
    │
    ├──→ QrScannerPage  (botón QR en AppBar)
    │       └──→ NoteReaderPage  (si se importa nota exitosamente)
    │
    └──→ ShareDialogPage  (texto compartido desde otra app)
            └──→ [SystemNavigator.pop() — cierra la app]
```

### Pantallas en detalle

#### 1. 🔑 `LoginPage` — Inicio de sesión

**Archivo:** `lib/screens/login_page.dart`

| Elemento | Descripción |
|---|---|
| Logo | Imagen `assets/launcher.png` (100px) + título "Mis Apuntes" (24px, w700) |
| Autenticación | Formulario email/contraseña con toggle login↔registro |
| Google Sign-In | Botón "Continuar con Google" con logo SVG de Google |
| Estados | Overlay modal de carga a pantalla completa; errores mapeados en español |
| Validación | No vacío en campos obligatorios |
| Navegación | Auth gate en `main.dart`: HomePage si hay sesión, LoginPage si no |
| Errores | `AuthService.mapAuthError()` traduce códigos de Firebase a mensajes legibles |
| Selector de color | Widget `_ColorSelectorWidget` integrado en la página |

#### 2. 🏠 `HomePage` — Pantalla principal

**Archivo:** `lib/screens/home_page.dart`

| Componente | Descripción |
|---|---|
| Drawer lateral | Avatar (72px), nombre, email, botón "Cerrar sesión" |
| Barra de búsqueda | Diseño píldora blanca, filtra en tiempo real título + contenido |
| Lista de notas | Tarjetas con barra de color izquierda, badge de título, pin, fecha, swipe-to-delete |
| Menú contextual | Long press: anclar/desanclar, ver, eliminar |
| FAB | Botón "+ Nueva" con icono `plus` |
| Selector de color | 8 círculos animados con `easeOutBack`, nombre con `AnimatedSwitcher` |
| Pull-to-refresh | `RefreshIndicator` para recargar notas |
| Scroll persistente | Guarda posición en `_scrollPosition`, restaura con `jumpTo()` |
| Estado vacío | Icono semitransparente + texto "No hay apuntes" |
| Filtro favoritos | Toggle para mostrar solo notas ancladas |

#### 3. 📖 `NoteReaderPage` — Visor de nota

**Archivo:** `lib/screens/note_reader_page.dart`

| Acción | Comportamiento |
|---|---|
| Reproducir | Navega a `NotePlayerPage`. Deshabilitado si texto > 500 caracteres |
| Eliminar | Diálogo de confirmación, luego `Navigator.popUntil` a HomePage |
| Tamaño de letra | Ciclo entre S (18px) / M (22px) / L (26px), adaptativo según longitud |
| Copiar | `Clipboard.setData()` + SnackBar de confirmación |
| Compartir | Captura PNG con `ScreenshotController` + `Share.shareXFiles()` |
| Editar | `Navigator.push()` a `NoteEditorPage`, actualiza vista al regresar |
| Selección de texto | `SelectableText` para copiar partes del contenido |

#### 4. ✏️ `NoteEditorPage` — Editor de nota

**Archivo:** `lib/screens/note_editor_page.dart`

| Funcionalidad | Detalle |
|---|---|
| Auto-numeración | `getNextNoteNumber()` escanea títulos existentes → `NOTA001`, `NOTA002`, ... |
| Editar existente | Carga título y contenido, muestra fechas de creación/actualización |
| Pegar texto | `Clipboard.getData()` con historial de deshacer (5 estados máx.) |
| Deshacer | Restaura contenido anterior al pegado |
| Guardado | Botón verde con checkmark. Guarda en SQLite (instantáneo) + Firebase (background) |
| Navegación | Nueva nota → `push(NoteReaderPage)`. Editar → `pop(savedNote)` |

#### 5. 🎬 `NotePlayerPage` — Reproductor de texto

**Archivo:** `lib/screens/note_player_page.dart`

| Característica | Descripción |
|---|---|
| Orientación | Fuerza landscape (horizontal) al entrar, restaura portrait al salir |
| Efecto marquesina | Texto scrolla de derecha a izquierda con `AnimationController` |
| Tap | Pausa / reanuda reproducción |
| Swipe vertical ↑↓ | Aumenta / reduce tamaño de letra (30–200px adaptativo) |
| Velocidad | 🐢 1x / 🏃 2x (default) / 🚀 3x |
| Tamaño adaptativo | Menos de 100 chars → 200px máx. Más de 1000 chars → 60px máx. |
| Visual | Fondo negro, texto blanco `w900`, fuente monospace, minimalista |

#### 6. 📷 `QrScannerPage` — Escáner QR

**Archivo:** `lib/screens/qr_scanner_page.dart`

| Funcionalidad | Detalle |
|---|---|
| Escaneo | `MobileScannerController` con detección de códigos QR |
| Decodificación | `QrUtils.decodeNote()` extrae título, contenido, hash, userId |
| Detección duplicados | `contentHash` SHA-256 → `findExistingByHash()` |
| Diálogo duplicado | Alerta con opciones: Cancelar / Importar duplicado |
| Linterna | Botón toggle para flash |
| Overlay visual | Marco con esquinas decorativas, línea de escaneo animada |
| Feedback | `HapticFeedback.mediumImpact()` al importar exitosamente |
| Navegación | `Navigator.pop(context, savedNote)` → HomePage abre NoteReaderPage |

#### 7. 📤 `ShareDialogPage` — Texto compartido

**Archivo:** `lib/screens/share_dialog_page.dart`

| Opción | Descripción |
|---|---|
| Nueva nota | Crea nota auto-numerada con el texto compartido |
| Agregar a existente | Muestra las 3 notas más recientes para elegir |
| Procesamiento | `_cleanText()` elimina comillas dobles/simples al inicio/final |
| Navegación | Al guardar: `SystemNavigator.pop()` cierra la app |

### Flujo de texto compartido

```
App externa → Android Share Intent → MainActivity
                                            │
                                            ▼
                                HomePage(sharedText: "...")
                                            │
                                            ▼
                                _handleSharedText()
                                            │
                                            ▼
                                ShareDialogPage(texto)
                                            │
                              ┌─────────────┴─────────────┐
                              ▼                           ▼
                        Nueva nota               Agregar a existente
                              │                           │
                              ▼                           ▼
                        StorageService              StorageService
                        .addNote()                  .updateNote()
                              │                           │
                              ▼                           ▼
                        SystemNavigator.pop()       SystemNavigator.pop()
```

---

## 🔌 APIs y Servicios

### Servicios locales

#### `DatabaseHelper` — SQLite

| Método | Descripción | SQL generado |
|---|---|---|
| `insert(note)` | Insertar nueva nota | `INSERT INTO notes ...` |
| `getNotes()` | Obtener todas las notas | `SELECT * FROM notes ORDER BY id DESC` |
| `getNotesByUser(userId)` | Notas de un usuario específico | `WHERE user_id = ?` |
| `update(note)` | Actualizar nota | `UPDATE notes SET ... WHERE id = ?` |
| `delete(id)` | Eliminar nota | `DELETE FROM notes WHERE id = ?` |
| `searchNotes(query)` | Buscar por título o contenido | `WHERE title LIKE ? OR content LIKE ?` |
| `getPendingNotes()` | Notas pendientes de sincronizar | `WHERE sync_status = 'pending'` |
| `togglePinned(id, isPinned)` | Anclar/desanclar favorito | `UPDATE notes SET is_pinned = ?` |
| `clearUserNotes(userId)` | Limpiar notas de un usuario | `DELETE FROM notes WHERE user_id = ?` |
| `updateFirestoreId(id, fId)` | Actualizar ID de Firestore | `UPDATE SET firestore_id = ?, sync_status = 'synced'` |
| `findNoteByContentHash(hash)` | Buscar por hash SHA-256 | `WHERE content_hash = ? LIMIT 1` |
| `insertImportedNote(note)` | Registrar importación QR | `INSERT INTO imported_notes ...` |
| `getPendingImportedNotes()` | Importaciones pendientes de sincronizar | `WHERE sync_status = 'pending'` |
| `clearImportedNotes(userId)` | Limpiar importaciones de un usuario | `DELETE WHERE imported_by_user_id = ?` |

### Servicios en la nube

#### `AuthService` — Firebase Auth

| Método | Descripción | Retorno |
|---|---|---|
| `signInWithGoogle()` | Inicio de sesión con Google (retorna `null` si se cancela) | `Future<User?>` |
| `signInWithEmail(email, pass)` | Inicio de sesión email/contraseña | `Future<User?>` |
| `signUpWithEmail(email, pass)` | Registro con email/contraseña | `Future<User?>` |
| `signOut()` | Cerrar sesión (Firebase + Google) | `Future<void>` |
| `mapAuthError(error)` | Traduce un error de auth a mensaje en español | `String` |
| `warmUp()` | Pre-calienta GoogleSignIn/Firebase para acelerar el primer toque | `Future<void>` |
| `firebaseAvailable` | ¿Está disponible Firebase? | `bool` (getter) |
| `currentUser` | Usuario actual | `User?` (getter) |
| `isAuthenticated` | ¿Está autenticado? | `bool` (getter) |
| `authStateChanges` | Stream de cambios de auth | `Stream<User?>` |

> **Nota:** Todos los métodos verifican si Firebase está disponible (`firebaseAvailable`) antes de ejecutarse. Si Firebase no está inicializado, retornan `null` o `false` sin lanzar excepciones. Los errores reales de Firebase (`FirebaseAuthException`, `PlatformException`) se propagan a la UI, que los traduce con `mapAuthError()`.

#### `FirestoreService` — Cloud Firestore

| Método | Descripción |
|---|---|
| `getNotes()` | Obtener todas las notas del usuario (filtradas por userId) |
| `addNote(note)` | Crear nueva nota en Firestore |
| `updateNote(note)` | Actualizar nota existente |
| `deleteNote(firestoreId)` | Eliminar nota de Firestore |
| `searchNotes(query)` | Búsqueda client-side (descarga todo, filtra en memoria) |
| `syncFromCloud()` | Traer todas las notas desde Firestore |
| `uploadToCloud(note)` | Subir nota (crear o actualizar según tenga `firestoreId`) |
| `addImportedNote(note)` | Registrar importación en colección `imported_notes` |
| `getImportedNotes()` | Obtener importaciones desde Firestore |
| `uploadImportedToCloud(note)` | Subir importación (crear si no existe) |

#### `StorageService` — Orquestador

| Método | Descripción |
|---|---|
| `getNotes()` | Obtener notas locales del usuario |
| `addNote(note)` | Guardar en SQLite (instantáneo) + Firebase (background) |
| `updateNote(note)` | Actualizar en SQLite + Firebase (background) |
| `deleteNote(id)` | Eliminar de SQLite + Firebase |
| `searchNotes(query)` | Buscar en SQLite local |
| `syncPendingNotes()` | Subir notas pendientes a Firebase |
| `syncFromCloud()` | Descargar notas de Firebase (borra locales y reinserta) |
| `forceFullSync()` | syncPendingNotes() + syncFromCloud() |
| `togglePinned(note)` | Anclar/desanclar con persistencia |
| `getNextNoteNumber()` | Calcular siguiente número para título NOTAxxx |
| `findExistingByHash(hash)` | Buscar duplicados por hash |
| `importNoteFromQr(...)` | Importar nota desde QR con registro de historial |

### Utilidades

#### `QrUtils`

| Método | Descripción |
|---|---|
| `computeHash(content)` | Hash SHA-256 del contenido (determinístico) |
| `encodeNote(note, [userId])` | Codifica nota como JSON compacto para QR |
| `decodeNote(qrData)` | Decodifica JSON de QR a `QrNoteData` |
| `isTooLong(note)` | Verifica si la nota supera el límite QR (~1700 chars) |
| `getEncodedLength(note)` | Longitud del JSON codificado |

**Formato QR (JSON):**
```json
{
  "v": 1,
  "t": "NOTA001",
  "c": "Contenido de la nota...",
  "h": "sha256hash...",
  "u": "firebaseUserId"
}
```

---

## 💾 Modelo de Datos

### Modelo `Note`

```dart
class Note {
  int? id;              // SQLite auto-increment (PK local)
  String title;         // Título (ej: "NOTA001")
  String content;       // Contenido del texto
  String createdAt;     // ISO 8601 timestamp
  String? updatedAt;    // ISO 8601 timestamp (última modificación)
  String? userId;       // Firebase Auth UID
  String? firestoreId;  // Document ID en Firestore
  String? syncStatus;   // 'local' | 'synced' | 'pending'
  bool isPinned;        // Anclado como favorito (default: false)
  String? contentHash;  // SHA-256 del contenido (para detectar duplicados QR)
}
```

### Modelo `ImportedNote`

```dart
class ImportedNote {
  int? id;                     // ID local en SQLite
  String contentHash;          // Hash SHA-256 del contenido
  String title;                // Título en el momento de importación
  String? sourceUserId;        // userId de quien compartió (del QR)
  String? importedByUserId;    // userId de quien escaneó
  int? createdNoteId;          // FK → notes.id
  String importedAt;           // Timestamp ISO 8601
  String syncStatus;           // 'local' | 'synced' | 'pending'
  String? firestoreId;         // Document ID en Firestore
}
```

### Esquema SQLite

```sql
-- Tabla: notes (versión 4)
CREATE TABLE notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT,
  user_id TEXT,
  firestore_id TEXT,
  sync_status TEXT DEFAULT 'pending',
  is_pinned INTEGER DEFAULT 0,
  content_hash TEXT
);

-- Tabla: imported_notes (nueva en versión 4)
CREATE TABLE imported_notes(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  content_hash TEXT NOT NULL,
  title TEXT NOT NULL,
  source_user_id TEXT,
  imported_by_user_id TEXT,
  created_note_id INTEGER,
  imported_at TEXT NOT NULL,
  sync_status TEXT DEFAULT 'pending',
  firestore_id TEXT
);
```

### Colección Firestore

**Colección:** `notes`

```json
{
  "title": "NOTA001",
  "content": "Texto de la nota...",
  "createdAt": "2026-07-06T10:30:00.000",
  "updatedAt": "2026-07-06T11:00:00.000",
  "userId": "firebase-auth-uid-123",
  "isPinned": false,
  "contentHash": "sha256hash..."
}
```

**Colección:** `imported_notes`

```json
{
  "contentHash": "sha256hash...",
  "title": "NOTA001",
  "sourceUserId": "uid-de-quien-compartio",
  "importedByUserId": "uid-de-quien-escanio",
  "createdNoteId": 42,
  "importedAt": "2026-07-06T12:00:00.000"
}
```

### Mapeo de campos

| Note (Dart) | SQLite | Firestore |
|---|---|---|
| `id` | `id` | — |
| `title` | `title` | `title` |
| `content` | `content` | `content` |
| `createdAt` | `created_at` | `createdAt` |
| `updatedAt` | `updated_at` | `updatedAt` |
| `userId` | `user_id` | `userId` |
| `firestoreId` | `firestore_id` | Document ID |
| `syncStatus` | `sync_status` | — |
| `isPinned` | `is_pinned` (0/1) | `isPinned` (bool) |
| `contentHash` | `content_hash` | `contentHash` |

### Migraciones de base de datos

| Versión | Cambios |
|---|---|
| 1 | Creación inicial de tabla `notes` |
| 2 | Agregar `user_id`, `firestore_id`, `sync_status` |
| 3 | Agregar `is_pinned` (INTEGER DEFAULT 0) |
| 4 | Agregar `content_hash` a `notes`. Crear tabla `imported_notes` |

---

## 🖥️ Interfaz de Usuario

### Sistema de temas

Basado en **Material Design 3** (`ColorScheme.fromSeed()`). La app ofrece **8 temas de color** personalizables:

| # | Nombre | Color | Hex |
|---|---|---|---|
| 0 | 🌊 **Teal Cyan** | ██ | `#009688` (default) |
| 1 | 🔵 Ocean Blue | ██ | `#2196F3` |
| 2 | 🟠 Sunset Coral | ██ | `#FF7043` |
| 3 | 🟢 Forest Green | ██ | `#4CAF50` |
| 4 | 🟣 Lavender | ██ | `#7E57C2` |
| 5 | 🟡 Sunrise Orange | ██ | `#FF9800` |
| 6 | 🩷 Rose Pink | ██ | `#EC407A` |
| 7 | ⚪ Slate Gray | ██ | `#607D8B` |

#### Persistencia

El índice del color se guarda en `SharedPreferences` (clave `colorIndex`). Se restaura al iniciar la app. El cambio de color se propaga globalmente mediante `AppTheme.colorNotifier` (un `ValueNotifier<int>`).

### Componentes visuales

| Componente | Estilo |
|---|---|
| Badge de título | Fondo `primaryContainer`, texto `onPrimaryContainer`, radius 8px, padding 12×6 |
| Tarjetas | Fondo blanco, sombra suave, radius 16–20px, barra de color izquierda 4px |
| Contenido | 14px, `grey.shade700`, height 1.4 |
| Fechas | 12px, `grey.shade500` |
| Editor | 20px, `black87`, height 1.8 |
| Iconos | `CupertinoIcons` (estilo iOS) en toda la app |
| Input | Fondo `grey.shade50`, radius 12px, padding 16px |
| Selector de color | Círculos 44×44 con sombra, check mark blanco, animación `easeOutBack` |

### Animaciones

| Animación | Ubicación | Curva / Detalle |
|---|---|---|
| Escale con bounce | Selector de color | `easeOutBack`, 300ms |
| Escalonada por item | Círculos de color | 50ms delay por círculo, `easeOut` |
| Switcher de texto | Nombre del color | `AnimatedSwitcher`, 200ms |
| Container animado | Círculo seleccionado | `AnimatedContainer`, 200ms |
| Sombra dinámica | Círculo seleccionado | Blur + spread animados |
| Marquesina | Note Player | `Curves.linear`, scroll infinito |
| Fade + scale | SweetAlert | Opacity + Transform.scale, 350ms |
| Línea de escaneo | QrScanner | `easeInOut`, 2s bucle |

---

## 🛠️ Tecnologías

### Stack completo

| Tecnología | Versión | Propósito |
|---|---|---|
| **Flutter** | ^3.9.0 | Framework de UI multiplataforma |
| **Dart** | ^3.9.0 | Lenguaje de programación |
| **SQLite** (sqflite) | ^2.4.2 | Base de datos local offline |
| **Firebase Core** | ^3.10.0 | SDK base de Firebase |
| **Firebase Auth** | ^5.4.0 | Autenticación de usuarios |
| **Cloud Firestore** | ^5.6.0 | Base de datos en la nube |
| **Google Sign-In** | ^6.2.2 | Inicio de sesión con Google |
| **SharedPreferences** | ^2.3.5 | Preferencias locales |
| **share_plus** | ^10.1.4 | Compartir contenido entre apps |
| **screenshot** | ^3.0.0 | Capturar widgets como imágenes |
| **qr_flutter** | ^4.1.0 | Generar códigos QR |
| **mobile_scanner** | ^6.0.2 | Escanear códigos QR con cámara |
| **crypto** | ^3.0.6 | Hash SHA-256 |
| **intl** | ^0.20.2 | Formateo de fechas |
| **path_provider** | ^2.1.5 | Rutas de archivos del sistema |
| **cupertino_icons** | ^1.0.8 | Iconos estilo iOS |

### Herramientas de desarrollo

| Herramienta | Propósito |
|---|---|
| `flutter_launcher_icons` | Generar iconos de la app |
| `flutter_lints` | Linting y análisis estático |
| `flutter_test` | Testing (SDK, no implementado aún) |

---

## 🚀 Cómo Empezar

### Requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install) ^3.9.0
- Dispositivo Android (físico o emulador) o iOS
- Cuenta de [Firebase](https://console.firebase.google.com/) (solo para funciones cloud)
- Editor recomendado: VS Code con extensiones Flutter / Android Studio

### Instalación

```bash
# 1. Clonar el repositorio
git clone <url-del-repositorio>
cd notas

# 2. Obtener dependencias
flutter pub get

# 3. Ejecutar en modo debug
flutter run

# 4. (Opcional) Construir APK de release
flutter build apk

# 5. (Opcional) Construir App Bundle para Play Store
flutter build appbundle
```

### Configuración de Firebase

#### 1. Crear proyecto en Firebase Console

1. Ir a [Firebase Console](https://console.firebase.google.com/)
2. Crear nuevo proyecto
3. Registrar app Android con el package name (ej: `com.example.notas`)
4. Descargar `google-services.json` y colocarlo en `android/app/`

#### 2. Habilitar servicios

En Firebase Console → Build:

- **Authentication:**
  - Habilitar "Email/Password"
  - Habilitar "Google" (configurar con SHA-1 de debug/release)

- **Firestore Database:**
  - Crear base de datos
  - Configurar reglas de seguridad (ver abajo)

#### 3. Reglas de seguridad de Firestore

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

> **Importante:** Sin Firebase configurado, la app funciona en modo 100% local sin pérdida de funcionalidad.

---

## 📚 Documentación Adicional

Toda la documentación detallada está disponible en la carpeta [`docs/`](docs/):

| Documento | Descripción |
|---|---|
| [`docs/index.md`](docs/index.md) | Documentación general y estado del proyecto |
| [`docs/arquitectura.md`](docs/arquitectura.md) | Arquitectura detallada, capas, flujo de datos |
| [`docs/pantallas.md`](docs/pantallas.md) | Descripción de cada pantalla y flujo de navegación |
| [`docs/procedimientos-tecnicos.md`](docs/procedimientos-tecnicos.md) | Sincronización, autenticación, scroll persistente |
| [`docs/temas-visuales.md`](docs/temas-visuales.md) | Sistema de colores, Material Design 3, animaciones |
| [`docs/modelo-de-datos.md`](docs/modelo-de-datos.md) | Modelo Note, esquema SQLite, Firestore, migraciones |
| [`docs/problemas-conocidos.md`](docs/problemas-conocidos.md) | Issues críticos, UX y técnicos documentados |
| [`docs/guia-desarrollo.md`](docs/guia-desarrollo.md) | Cómo compilar, configurar Firebase, reglas de seguridad |

---

## 🧪 Testing

Actualmente el proyecto **no tiene tests automatizados**. La dependencia `flutter_test` está incluida en `pubspec.yaml` pero no hay archivos de test implementados.

### Plan de testing propuesto

- [ ] Tests unitarios para `DatabaseHelper` (CRUD, migraciones)
- [ ] Tests unitarios para `QrUtils` (encode, decode, hash)
- [ ] Tests unitarios para `Note` (serialización, copyWith)
- [ ] Tests de widget para `LoginPage` (autenticación, toggle)
- [ ] Tests de widget para `HomePage` (lista, búsqueda, filtros)
- [ ] Tests de integración (flujo completo: crear → leer → editar)

---

## 🤝 Contribuir

Las contribuciones son bienvenidas. Por favor:

1. Haz fork del proyecto
2. Crea una rama (`git checkout -b feature/nueva-funcionalidad`)
3. Haz tus cambios
4. Asegúrate de que el proyecto compile sin errores (`flutter analyze`)
5. Envía un Pull Request

### Reportar problemas

Si encuentras un bug o tienes una sugerencia, [abre un issue](link-al-repositorio/issues) con:

- Descripción del problema
- Pasos para reproducir
- Comportamiento esperado vs real
- Captura de pantalla (si aplica)

---

## 📄 Licencia

Este proyecto está bajo la licencia MIT. Ver el archivo [LICENSE](LICENSE) para más detalles.

---

<p align="center">
  Hecho con ❤️ y Flutter
</p>
