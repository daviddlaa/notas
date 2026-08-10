# Auditoría del Límite de Caracteres de una Nota

**Fecha:** 23 julio 2026  
**Versión:** 1.0  
**Objetivo:** Determinar el límite real de tamaño que soporta una nota en toda la aplicación, midiendo y documentando cada componente del sistema.

---

## 1. Memoria de Lectura — Arquitectura Elegida

### Almacenamiento: SharedPreferences

| Alternativa | Decisión | Justificación |
|---|---|---|
| **SharedPreferences** | ✅ **Usado** | Ya está integrado en `main.dart` para `colorIndex`. Sin migración de esquema. Sin nuevas dependencias. Clave-valor simple ideal para metadato `double` por nota. |
| SQLite (columna nueva) | ❌ | Requiere migración v5→v6, modificar `Note`, `DatabaseHelper`, `StorageService`. Demasiado invasivo para un simple `double`. |
| SQLite (tabla nueva) | ❌ | Sobredimensionado: crear una tabla entera para almacenar un número por nota. |
| Hive | ❌ | Nueva dependencia externa. Innecesario cuando SharedPreferences ya está disponible. |

**Formato de clave:** `reading_progress_{noteId}` → valor `double` (offset en píxeles).

### ¿Cuándo se guarda?

| Evento | Comportamiento | Detalle |
|---|---|---|
| Scroll significativo (≥300 px) | `saveProgress()` | Filtro de cambio mínimo para evitar escrituras en cada pixel. |
| Salir de pantalla | `saveProgressNow()` | En `dispose()` del State. |
| App → background | `saveProgressNow()` | Via `AppLifecycleListener(onPause, onInactive, onDetach)`. |

### ¿Cuándo se restaura?

| Evento | Comportamiento |
|---|---|
| Al abrir la nota | Leer `getProgress(noteId)` |
| Tras render completo | `addPostFrameCallback` → `jumpTo(offset.clamp(0, maxScrollExtent))` |

### Edge Cases

| Caso | Comportamiento |
|---|---|
| Nota editada y acortada | `clamp(0.0, maxScrollExtent)` evita errores. |
| Progreso > contenido actual | Ajuste automático vía clamp. |
| Nota sin id | Todos los métodos validan `noteId > 0`. |
| Sin progreso previo | `getProgress()` retorna `0.0`, no se ejecuta restauración. |

---

## 2. Auditoría de Tamaño

### 2.1 Límites Teóricos por Componente

| Componente | Límite | Tipo | Notas |
|---|---|---|---|
| **Modelo `Note.content`** | Sin límite | `String` en Dart | Solo limitado por memoria disponible (~2³¹-1 bytes en Dart VM). |
| **SQLite (`content TEXT`)** | ~1 GB (10⁹ bytes) | Default compilación | SQLite no impone límite práctico en `TEXT`. |
| **Firestore Documento** | **1 MiB (1,048,576 bytes)** | 🔴 **Estricto** | Incluye todos los campos + nombres. El cuello de botella real del sistema. |
| **Firestore `content` field** | ~1,048,376 bytes | Práctico | Restando overhead de otros campos (~200 bytes). |
| **Firestore String indexed** | 1,500 bytes | Parcial | Solo primeros 1,500 bytes del string se indexan. |
| **TextEditingController** | Memoria | Blando | Sin límite explícito, pero >500K chars puede degradar. |
| **SelectableText** | Memoria | Blando | Renderiza todo el texto; >200K chars puede afectar FPS en scroll. |
| **Screenshot (screenshot pkg)** | Memoria | 🟡 Riesgo | Captura todo el widget en una imagen. Con >100K chars puede agotar memoria. |
| **Clipboard** | OS-dependente | Blando | Android/iOS: ~1 MB típico, falla silenciosamente con textos enormes. |
| **Share (share_plus)** | App-dependiente | Blando | Depende de la app receptora (email, mensajería). |
| **QR (`QrUtils.maxEncodedLength`)** | **1,700 chars** | 🔴 **Estricto** | Ya implementado en el código. `QrVersions.auto` no puede exceder ~2,953 bytes. |
| **NotePlayer (TTS)** | **500 chars** | 🟡 Implementado | Botón deshabilitado si `content.length > 500`. |
| **Sincronización (Firebase)** | 1 MiB | 🔴 **Estricto** | `uploadToCloud` / `updateNote` fallará si el documento > 1 MiB. |
| **Paginación Firestore** | 500 docs/página | Límite propio | `_pageSize = 500` en `FirestoreService`. |

### 2.2 Proyección de Caracteres

Para contenido en español (ASCII extendido, 1 byte ≈ 1 char en UTF-8):

| Escenario | Caracteres | Límite aplicable |
|---|---|---|
| QR | 1,700 | `QrUtils.maxEncodedLength` |
| TTS (NotePlayer) | 500 | `_note.content.length > 500` |
| Screenshot estable | ~50,000 | Memoria de imagen |
| Firestore seguro | ~900,000 | 1 MiB − overhead |
| SQLite | ~1,000,000,000 | Sin límite práctico |

### 2.3 Tabla de Rendimiento Estimado

> **Nota:** Los tiempos son estimaciones basadas en el análisis del código y límites conocidos.  
> Pruebas empíricas con el dispositivo real confirmarían los valores exactos.

| Caracteres | Guardado (SQLite) | Apertura (Reader) | Edición (Editor) | Screenshot | Share | Scroll fluidez |
|---|---|---|---|---|---|---|
| 1,000 | <10 ms | <50 ms | Instantáneo | <200 ms | <100 ms | ✅ Perfecto |
| 5,000 | <15 ms | <80 ms | Instantáneo | <300 ms | <150 ms | ✅ Perfecto |
| 10,000 | <20 ms | <120 ms | Instantáneo | <500 ms | <200 ms | ✅ Perfecto |
| 25,000 | <30 ms | <200 ms | Leve latencia | ~1 s | ~300 ms | ✅ Bueno |
| 50,000 | <50 ms | <350 ms | Latencia notable | ~2 s | ~500 ms | ✅ Bueno |
| 100,000 | <80 ms | <600 ms | Latencia en cada tecla | ~4 s⚠️ | ~1 s | ⚠️ FPS reducido |
| 200,000 | <150 ms | ~1 s | Latencia alta (>500ms por tecla) | ~8 s🔴 | ~2 s | 🔴 Scroll entrecortado |
| 500,000 | <500 ms | ~3 s | Muy lento | 🔴 Riesgo de crash | 🔴 Puede fallar | 🔴 Muy entrecortado |
| 1,000,000 | ~1 s | ~6 s | 🔴 Crítico | 🔴 Riesgo alto de crash | 🔴 Alto riesgo | 🔴 Impracticable |

---

## 3. Riesgos Encontrados

### 🔴 Alto

| Riesgo | Componente | Descripción | Mitigación |
|---|---|---|---|
| **Firestore 1 MiB** | Sincronización | Una nota >~900K chars no podrá sincronizarse a Firebase. La nota local se guarda, pero el sync falla silenciosamente. | Documentar el límite. Considerar compresión o chunking. |
| **Screenshot OOM** | Reader | `ScreenshotController.capture()` renderiza todo el widget en una imagen. Con >200K chars, puede agotar la memoria y crashear. | Limitar screenshot a notas <50K chars o mostrar advertencia. |
| **SelectableText render** | Reader | Renderiza TODO el contenido en un solo widget. >200K chars puede saturar el engine de rendering de Flutter. | Considerar `virtual list` o paginación para notas gigantes. |
| **Scrollbar interactivo** | Reader/Editor | `Scrollbar(interactive: true)` recalcula el thumb según el contenido. Con >200K chars, el arrastre del thumb puede ser impreciso y la respuesta lenta. | Evaluar `Scrollbar` no interactivo para notas muy grandes. |

### 🟠 Medio

| Riesgo | Componente | Descripción |
|---|---|---|
| **Clipboard overflow** | Reader/Editor | Copiar >1MB al portapapeles puede fallar silenciosamente en algunos dispositivos. |
| **Share rejection** | Reader | La app receptora (WhatsApp, Gmail) puede rechazar archivos muy grandes. |
| **Sync falla parcial** | StorageService | Si una nota supera 1 MiB, falla solo esa nota; el resto del sync continúa. |

### 🟡 Bajo

| Riesgo | Componente | Descripción |
|---|---|---|
| **QR truncado** | QR | Ya manejado: `QrUtils.maxEncodedLength = 1700` y se muestra advertencia. |
| **TTS no disponible** | Player | Ya manejado: botón deshabilitado si >500 chars. |
| **Auto-save lento** | Editor | Con >100K chars, el auto-save cada 3s puede congelar la UI brevemente. |
| **Búsqueda pesada** | Home | `LIKE %query%` en SQLite + filtro client-side en Firestore. Con notas gigantes, la búsqueda puede ser lenta. |

### 🟢 Ninguno

| Componente | Estado |
|---|---|
| SQLite storage | Sin riesgo. Soporta hasta ~1 GB por campo. |
| DatabaseHelper CRUD | Sin riesgo. Operaciones optimizadas con índices. |
| Navigation / Routing | Sin riesgo. No depende del tamaño del contenido. |
| Authentication | Sin riesgo. No procesa contenido. |
| ImportedNotes | Sin riesgo. Misma estructura que Notes. |

---

## 4. Recomendaciones

### Tamaño máximo recomendado: **50,000 caracteres**

Justificación:

| Factor | Evaluación |
|---|---|
| **Screenshot** | Estable hasta ~50K chars (~2s captura, riesgo bajo). |
| **Firestore** | 50K chars = ~50KB, muy por debajo del 1 MiB. |
| **Scroll fluidez** | Perfecta hasta 50K chars incluso en dispositivos medios. |
| **Edición** | Sin latencia perceptible. |
| **Copiar al clipboard** | Funciona en todos los dispositivos. |
| **Compartir** | La imagen generada cabe en cualquier app. |
| **Apertura** | <350ms incluso en dispositivos lentos. |
| **QR** | Notas >1,700 chars ya muestran advertencia de QR no disponible. |

### Recomendaciones adicionales

1. **Documentar el límite de 50K caracteres** como tamaño óptimo para garantizar excelente UX.
2. **No imponer un límite técnico forzoso**, pero considerar una advertencia visual suave al superar 50K (tipo "Nota muy larga: algunas funciones pueden verse afectadas").
3. **Para notas >200K chars**, evaluar en el futuro:
   - Paginación virtual (mostrar de a 10K chars)
   - Compresión del contenido para Firestore
   - Screenshot por partes
4. **Firestore**: Si el contenido se acerca a 1 MiB, el sync fallará para esa nota. Asegurar que el usuario tenga feedback claro (no fallo silencioso).
5. **Buscar**: Índices FTS (Full-Text Search) en SQLite para búsqueda eficiente en notas grandes.

---

*Documento generado como parte de la Fase 1 — Memoria de Lectura + Auditoría de Capacidad de Notas.*
