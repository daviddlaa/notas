# Arquitectura del Proyecto

## Estructura de Carpetas

```
notas/
├── lib/
│   ├── main.dart                    # Punto de entrada
│   ├── database/
│   │   └── database_helper.dart     # Gestión SQLite local
│   ├── models/
│   │   └── note.dart                # Modelo Note
│   ├── screens/
│   │   ├── home_page.dart           # Pantalla principal
│   │   ├── login_page.dart          # Inicio de sesión
│   │   ├── note_editor_page.dart    # Editor de notas
│   │   ├── note_player_page.dart    # Reproductor marquesina
│   │   ├── note_reader_page.dart    # Visor de nota
│   │   └── share_dialog_page.dart   # Texto compartido
│   ├── services/
│   │   ├── auth_service.dart        # Autenticación Firebase + Google
│   │   ├── firestore_service.dart   # CRUD en Firebase Firestore
│   │   └── storage_service.dart     # Capa de abstracción SQLite + Firebase
│   ├── theme/
│   │   └── app_theme.dart           # Temas y colores
│   └── widgets/
│       └── note_card.dart           # [NO USADO] Tarjeta de nota
├── docs/                            # Documentación
├── pubspec.yaml
├── build.bat
├── PRIVACY_POLICY.md
├── README.md
└── TODO.md
```

---

## Patrón de Arquitectura: Service Layer

La aplicación sigue un patrón simple de **capas de servicio** sin gestor de estado global:

```
┌─────────────────────────────────────────────────────────┐
│                     UI Layer                             │
│  Pantallas (StatefulWidgets) + Widgets                   │
│  Estado local con setState()                             │
├─────────────────────────────────────────────────────────┤
│                   Service Layer                          │
│  ┌──────────────┐  ┌──────────────────┐  ┌───────────┐  │
│  │ AuthService   │  │ StorageService   │  │ Firestore │  │
│  │ (FirebaseAuth)│  │ (Orquestador)    │  │ Service   │  │
│  └──────────────┘  └────────┬─────────┘  └───────────┘  │
│                             │                            │
├─────────────────────────────┼───────────────────────────┤
│                  Data Layer │                            │
│              ┌──────────────▼──────────┐                 │
│              │   DatabaseHelper        │                 │
│              │   (SQLite via sqflite)  │                 │
│              └─────────────────────────┘                 │
├─────────────────────────────────────────────────────────┤
│                      Models                              │
│                    ┌──────────┐                          │
│                    │   Note   │                          │
│                    └──────────┘                          │
└─────────────────────────────────────────────────────────┘
```

### Capas

1. **UI Layer** — `screens/` y `widgets/`
   - StatefulWidgets con estado local (`setState()`)
   - Sin gestor de estado global (Provider, Riverpod, Bloc, etc.)
   - Cada pantalla maneja su propio ciclo de vida y carga de datos

2. **Service Layer** — `services/`
   - `AuthService`: wrapper sobre FirebaseAuth + GoogleSignIn
   - `StorageService`: orquestador que coordina SQLite y Firestore
   - `FirestoreService`: CRUD directo contra Cloud Firestore

3. **Data Layer** — `database/`
   - `DatabaseHelper`: singleton que maneja SQLite con sqflite
   - Contiene todas las operaciones CRUD y migraciones

4. **Models** — `models/`
   - `Note`: modelo con métodos `toMap()`, `fromMap()`, `toFirestoreMap()`, `fromFirestoreMap()`, `copyWith()`

---

## Flujo de Datos (guardado de nota)

```
Usuario escribe → UI (NoteEditorPage)
                       │
                       ▼
              StorageService.addNote()
                       │
               ┌───────┴───────┐
               ▼               ▼
          SQLite.insert()   Firebase.addNote()
          (instantáneo)     (background, sin await)
               │               │
               ▼               ▼
          Nota guardada    firestoreId recibido
          con id local     → SQLite.update(firestoreId, syncStatus='synced')
```

---

## Gestión de Estado

- **No hay estado global.** Cada pantalla es un `StatefulWidget` que usa `setState()`.
- Las preferencias de color se persisten en `SharedPreferences`.
- La autenticación se maneja via `FirebaseAuth.authStateChanges()` stream.
- No se usa Provider, Riverpod, Bloc, ni ningún paquete de estado.

---

## Entry Point (main.dart)

```
main()
├── WidgetsFlutterBinding.ensureInitialized()
├── Firebase.initializeApp()
├── DatabaseHelper.instance.database (inicializar SQLite)
├── SharedPreferences.getInstance() (cargar colorIndex)
├── SystemChrome.setSystemUIOverlayStyle() (status bar)
└── runApp(NotesApp(initialColorIndex))
```

`NotesApp` es un StatefulWidget que mantiene `_currentColorIndex` y lo pasa a toda la app. Al cambiar de color, persiste en SharedPreferences y refresca el tema via `setState()`.
