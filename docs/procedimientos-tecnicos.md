# Procedimientos Técnicos

## 1. Sincronización SQLite ↔ Firebase

El sistema de sincronización es **offline-first** con dos capas:

```
StorageService (capa de abstracción)
├── DatabaseHelper (SQLite local)     → siempre disponible
└── FirestoreService (Firebase Cloud) → opcional, requiere auth
```

### Flujo de guardado

```
1. SQLite.insert(note)                    ← Instantáneo, siempre funciona
2. Note syncStatus = 'pending'
3. Firebase.addNote(note)                 ← Background (sin await)
4. SQLite.update(firestoreId, 'synced')   ← Cuando Firebase responde
```

### Estrategia

- **Offline:** La app funciona completamente sin conexión
- **Velocidad:** El usuario nunca espera por Firebase
- **Resiliencia:** Si Firebase falla, la nota queda como `pending` y se sincroniza después

### Sincronización completa

```dart
// Subir notas pendientes a Firebase
StorageService.syncPendingNotes();

// Descargar todas las notas del cloud (SOBRESCRIBE locales)
StorageService.syncFromCloud();

// Hacer ambas operaciones
StorageService.forceFullSync();
```

### Al iniciar sesión / abrir app

```dart
// 1. Subir notas que quedaron pendientes
await StorageService.syncPendingNotes();

// 2. Descargar notas del cloud para el usuario actual
await StorageService.syncFromCloud();

// 3. Recargar UI
final notes = await StorageService.getNotes();
```

### ⚠️ Advertencia

`syncFromCloud()` **limpia todas las notas locales del usuario** y las reemplaza con las del cloud. Esto puede causar pérdida de datos si hay notas no subidas. Primero se ejecuta `syncPendingNotes()`, pero no es una operación atómica.

---

## 2. Autenticación

### AuthService

```dart
// Iniciar sesión con Google
User? user = await AuthService.signInWithGoogle();

// Iniciar sesión con email/contraseña
User? user = await AuthService.signInWithEmail(email, password);

// Registrarse con email/contraseña
User? user = await AuthService.signUpWithEmail(email, password);

// Cerrar sesión (Firebase + Google)
await AuthService.signOut();

// Verificar si está autenticado
bool autenticado = AuthService.isAuthenticated;

// Stream de cambios de autenticación
Stream<User?> authStream = AuthService.authStateChanges;
```

### Google Sign-In

Usa el paquete `google_sign_in` con scopes de email y perfil. El flujo es:

1. Usuario toca "Continuar con Google"
2. GoogleSignIn muestra selector de cuentas
3. Se obtiene `accessToken` e `idToken`
4. Se crea `GoogleAuthProvider.credential`
5. Se autentica en Firebase con `signInWithCredential`
6. Si el usuario cancela, retorna `null`

---

## 3. Manejo de Texto Compartido

La app recibe texto de otras aplicaciones vía Android Share Intent:

1. El texto se pasa a `HomePage` como parámetro `sharedText`
2. En `initState()`, se llama a `_handleSharedText()`
3. Se abre `ShareDialogPage` con el texto
4. Usuario elige: nueva nota o agregar a existente
5. `_cleanText()` elimina comillas del texto recibido
6. Al guardar, se cierra la app con `SystemNavigator.pop()`

---

## 4. Auto-Numeración de Títulos

```dart
// Obtener el siguiente número disponible
int nextNum = await StorageService.getNextNoteNumber();

// Generar título: NOTA001, NOTA002, etc.
String title = 'NOTA${nextNum.toString().padLeft(3, '0')}';
```

La función `getNextNoteNumber()` escanea todos los títulos existentes, busca los que empiezan con "NOTA", extrae el número, y retorna el siguiente disponible.

---

## 5. Scroll Persistente

`HomePage` guarda la posición del scroll en cada cambio y la restaura al regresar de otras pantallas.

```dart
// Guardar posición
void _saveScrollPosition() {
  if (_scrollController.hasClients) {
    _scrollPosition = _scrollController.offset;
  }
}

// Restaurar posición
void _restoreScrollPosition() {
  final maxScroll = _scrollController.position.maxScrollExtent;
  final targetPosition = _scrollPosition.clamp(0.0, maxScroll);
  _scrollController.jumpTo(targetPosition);
}
```

---

## 6. Manejo de Errores

Actualmente, los errores se manejan de forma básica:

```dart
try {
  // operación
} catch (e) {
  print('Error en operación: $e');
  return null; // o valor por defecto
}
```

- Los errores de red/Firebase se imprimen con `print()`
- No hay logging estructurado
- No hay reporte de errores remoto (Crashlytics, Sentry, etc.)
- Los errores de UI se muestran via `SnackBar`

---

## 7. Configuración de Base de Datos

### Inicialización

```dart
// En main.dart
await DatabaseHelper.instance.database;
```

El `DatabaseHelper` es un **singleton**:

```dart
static final DatabaseHelper instance = DatabaseHelper._init();
DatabaseHelper._init();
```

### Migraciones

| Versión | Cambio |
|---|---|
| 1 | Tabla notes inicial |
| 2 | Agregar `user_id`, `firestore_id`, `sync_status` |
| 3 | Agregar `is_pinned` |

Ver [modelo de datos](modelo-de-datos.md) para esquema SQL completo.
