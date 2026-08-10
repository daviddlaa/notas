# Pantallas y Flujo de Navegación

## Diagrama de Navegación

```
LoginPage
    │
    ▼ (autenticación exitosa)
HomePage
    │
    ├──→ NoteReaderPage (tap en nota)
    │       │
    │       ├──→ NoteEditorPage (botón Editar)
    │       │       └──→ NoteReaderPage (al guardar)
    │       │
    │       └──→ NotePlayerPage (botón Reproducir)
    │
    ├──→ NoteEditorPage (FAB + Nueva)
    │       └──→ NoteReaderPage (al guardar)
    │
    └──→ ShareDialogPage (texto compartido desde otra app)
```

---

## 1. LoginPage — Inicio de Sesión

**Archivo:** `lib/screens/login_page.dart`

### Propósito
Autenticar al usuario para acceder a la app.

### Flujo
1. Al abrir la app, un **auth gate** (`main.dart`) decide la pantalla inicial: si ya hay sesión activa en Firebase entra directo a `HomePage`; si no, muestra `LoginPage`.
2. Formulario con campos de correo y contraseña (toggle login↔registro)
3. Botón principal: "Iniciar sesión" / "Registrarse"
4. Opción "Continuar con Google" usando Google Sign-In
5. Tras autenticarse exitosamente, el auth gate navega a `HomePage` (sin parpadeo)
6. La sesión persiste automáticamente (Firebase Auth)

### Estados visuales
| Estado | Comportamiento |
|---|---|
| Cargando | **Overlay modal a pantalla completa** con spinner y mensaje ("Conectando…", "Iniciando sesión…", "Registrando…"). Único indicador de carga; bloquea la UI y evita el doble tap |
| Error | Mensajes traducidos por `AuthService.mapAuthError()`: códigos de Firebase → español (`invalid-email`, `wrong-password`, `too-many-requests`, `network-request-failed`, `account-exists-with-different-credential`, etc.) |
| Cancelación | Cancelar el picker de Google **no muestra error** |
| Toggle | Cambia entre login/registro, limpia errores |

### Componentes
- Imagen `assets/launcher.png` como logo (100px)
- Título "Mis Apuntes" (24px, w700)
- Campo email con icono `mail` y teclado tipo email
- Campo contraseña con icono `lock` y texto oculto (toggle de visibilidad)
- Divisor "o" con líneas horizontales
- Botón "Continuar con Google" con logo SVG de Google
- Animación de entrada escalonada (logo → título → subtítulo → Google → inferior)

---

## 2. HomePage — Pantalla Principal

**Archivo:** `lib/screens/home_page.dart`

### Propósito
Listar, buscar y gestionar todas las notas del usuario.

### Flujo
1. Al iniciar: carga notas desde SQLite
2. Sincroniza en background: `syncPendingNotes()` + `syncFromCloud()`
3. Muestra lista de notas como tarjetas
4. Barra de búsqueda en la parte superior (filtra en tiempo real)
5. Drawer lateral con avatar, nombre, email y cerrar sesión
6. FAB "+ Nueva" para crear nota
7. Menú contextual (long press) con opciones
8. Swipe-to-delete con confirmación

### Componentes principales

**Drawer lateral**
- Header con color primary que muestra:
  - Avatar del usuario (CircleAvatar 72px, foto de Google o icono)
  - Nombre del usuario (`displayName`)
  - Correo electrónico
- Botón "Cerrar Sesión" con confirmación

**Barra de búsqueda**
- Diseño tipo píldora blanca con sombra
- Icono de búsqueda a la izquierda
- Botón "X" para limpiar cuando hay texto
- Filtra en tiempo real sobre título y contenido

**Lista de tarjetas**
- Barra de color izquierda (4px, color primary del tema)
- Badge de título sobre `primaryContainer`
- Icono de pin (anclar/desanclar) a la derecha
- Contenido (1-2 líneas con ellipsis)
- Fecha de creación con icono de reloj
- Swipe-to-delete con fondo rojo e icono trash

**Menú contextual (long press)**
- Anclar/Desanclar como favorito
- Ver nota
- Eliminar

**FAB**
- Icono `plus` con texto "Nueva" debajo

### Funcionalidades
- Scroll persistente (guarda/restaura posición)
- Pull-to-refresh (RefreshIndicator)
- Filtro de solo favoritos (`_showPinnedOnly`)
- Ordenamiento: favoritos primero, luego por fecha descendente
- Estado vacío con icono y mensaje descriptivo

### Sub-widget: `_ColorSelectorWidget`
Widget separado con estado propio para el selector de color:
- Animación de entrada con `TweenAnimationBuilder` y `easeOutBack`
- 8 círculos de color (44x44) con sombra
- Check mark blanco en el seleccionado
- Animación escalonada (50ms de delay por color)
- Nombre del color con `AnimatedSwitcher`

---

## 3. NoteReaderPage — Visor de Nota

**Archivo:** `lib/screens/note_reader_page.dart`

### Propósito
Leer una nota a pantalla completa con opciones de compartir y editar.

### Flujo
1. Muestra nota con título en badge, fecha de creación y contenido
2. Contenido seleccionable (`SelectableText`)
3. Barra inferior con acciones: Copiar, Compartir, Editar
4. Toolbar superior: Reproducir, Eliminar, Cambiar tamaño de letra
5. Botón "Reproducir" deshabilitado si texto > 500 caracteres

### Acciones

| Botón | Acción | Detalle |
|---|---|---|
| Reproducir | Navega a NotePlayerPage | Deshabilitado si >500 chars |
| Eliminar | Diálogo de confirmación | Redirige a HomePage |
| Tamaño | Ciclo entre 3 tamaños | 18 / 22 / 26 (según longitud) |
| Copiar | Copia al portapapeles | SnackBar de confirmación |
| Compartir | Captura como PNG y comparte | Usa screenshot + share_plus |
| Editar | Navega a NoteEditorPage | Actualiza vista al regresar |

### Compartir como imagen
1. `ScreenshotController.capture()` con pixelRatio 3.0
2. Guarda PNG en directorio temporal
3. Comparte con `Share.shareXFiles()`

### Back behavior
Usa `PopScope` con `onPopInvokedWithResult` para navegar al inicio (`popUntil`).

---

## 4. NoteEditorPage — Editor de Nota

**Archivo:** `lib/screens/note_editor_page.dart`

### Propósito
Crear una nota nueva o editar una existente.

### Flujo
1. **Nueva nota:** genera título automático "NOTA001", "NOTA002", etc.
2. **Editar:** carga título y contenido existentes
3. Muestra título en badge editable, fechas, y textarea grande
4. Barra inferior con acciones: Pegar, Deshacer, Guardar
5. Guardado instantáneo (SQLite primero, Firebase en background)

### Auto-numeración
- Formato: `NOTA` + número de 3 dígitos
- `getNextNoteNumber()` escanea títulos existentes
- Ejemplo: NOTA001, NOTA002, ..., NOTA100

### Historial de deshacer
- Guarda hasta 5 estados del contenido antes de pegar
- Botón "Deshacer" disponible cuando hay historial
- Útil para revertir pegados accidentales

### Guardado
- **Nueva nota:** guarda y navega a NoteReaderPage
- **Editar:** guarda y vuelve con resultado (`Navigator.pop(context, savedNote)`)

---

## 5. NotePlayerPage — Reproductor de Texto

**Archivo:** `lib/screens/note_player_page.dart`

### Propósito
Reproducir texto en modo marquesina horizontal a pantalla completa.

### Flujo
1. Fuerza orientación landscape (horizontal)
2. Texto scrolla de derecha a izquierda (efecto marquesina)
3. Tap → pausa/reproduce
4. Swipe vertical → ajusta tamaño de letra
5. Botones de velocidad: 🐢 1x, 🏃 2x (default), 🚀 3x
6. Indicador PLAY/PAUSE y tamaño de letra actual

### Comportamiento

| Acción | Resultado |
|---|---|
| Tap | Pausa / reanuda reproducción |
| Swipe ↑ | Aumenta tamaño de letra |
| Swipe ↓ | Reduce tamaño de letra |
| Botón velocidad | Cambia velocidad de scroll |
| Botón X | Cierra y restaura orientación |

### Técnico
- `AnimationController` con `Tween<double>(begin: 1.0, end: -2.0)`
- Velocidad base: `(length / 10).clamp(10, 60)` segundos
- Tamaño máximo adaptativo (30-200px según longitud y emojis)
- `Curves.linear` para scroll constante
- Restaura orientación portrait al salir

### Visual
- Fondo negro total
- Texto blanco, `FontWeight.w900`, fuente monospace
- Diseño minimalista sin distracciones

---

## 6. ShareDialogPage — Texto Compartido

**Archivo:** `lib/screens/share_dialog_page.dart`

### Propósito
Manejar texto recibido desde otras aplicaciones (Android Share Intent).

### Flujo
1. Muestra vista previa del texto recibido
2. Opción "Nueva nota" → crea nota auto-numerada
3. Opción "Agregar a existente" → lista las 3 notas más recientes
4. Limpia comillas del texto antes de guardar
5. Al guardar: navega de vuelta y cierra la app (`SystemNavigator.pop()`)

### Procesamiento de texto
- `_cleanText()` elimina comillas dobles o simples al inicio/final
- Elimina espacios extra al inicio y final
- Previene contenido mal formateado

### Navegación
- Recibe texto via `HomePage.sharedText` (parámetro)
- `onSharedTextHandled` callback para notificar manejo completado
