# Auditoría y Reorganización Profesional — Proyecto Notes (Flutter)

> **Documento de Diagnóstico Técnico v1.0**
> Fecha: Julio 2026
> Estado: ⏸️ Pendiente de aprobación — NO mover archivos aún

---

## Índice

1. [Resumen Ejecutivo](#1-resumen-ejecutivo)
2. [Estado Actual del Proyecto](#2-estado-actual-del-proyecto)
3. [Problemas Encontrados](#3-problemas-encontrados)
4. [Análisis Detallado por Capa](#4-análisis-detallado-por-capa)
   - 4.1 Estructura Física
   - 4.2 Proyecto Flutter
   - 4.3 VS Code
   - 4.4 Python
   - 4.5 Git
   - 4.6 Recursos y Assets
   - 4.7 Dependencias
5. [Riesgos y Referencias Rotas](#5-riesgos-y-referencias-rotas)
6. [Recomendación de Estructura Profesional](#6-recomendación-de-estructura-profesional)
7. [Plan de Migración Paso a Paso](#7-plan-de-migración-paso-a-paso)
8. [Estimación de Tiempo y Riesgo](#8-estimación-de-tiempo-y-riesgo)

---

## 1. Resumen Ejecutivo

El proyecto Notes Flutter presenta un **anidamiento excesivo de carpetas `notas/` (3-4 niveles)**, un **entorno virtual Python huérfano** (sin proyecto Python asociado), y una **ubicación incorrecta del repositorio Git** respecto a la raíz del proyecto Flutter.

### Gravedad general: 🟡 Media

| Aspecto | Gravedad |
|---|---|
| Anidamiento de carpetas | 🟠 Alta |
| Git repo mal ubicado | 🟡 Media |
| Python venv huérfano | 🟢 Baja |
| VS Code sin configuración Flutter | 🟡 Media |
| build.bat funcional (por coincidencia) | 🟢 Baja |
| Assets duplicados / basura | 🟡 Media |

---

## 2. Estado Actual del Proyecto

### Estructura Física Real (descubierta por auditoría)

```
C:\Users\david\Desktop\notas\                        ★ NIVEL 0 — Raíz del escritorio
│   (vacío — sin .git, sin pubspec, sin proyecto)
│
└── notas\                                            ★ NIVEL 1 — Git repo root
    │   .git\                                         ← 🟠 Repositorio Git
    │   .gitignore                                    ← Ignora NOTAS/notas/build/, android/, ios/, etc.
    │   .vscode\                                      ← settings.json (solo Java config)
    │   .venv\                                        ← 🟢 Python venv (14MB, sin projecto)
    │   .aider.chat.history.md                        ← Historial de Aider
    │   .aider.input.history
    │   .aider.tags.cache.v4\
    │   build.bat                                     ← cd notas\notas && flutter build apk --debug ✅
    │   package.json                                  ← Dependencia única: pngjs (705KB node_modules)
    │   package-lock.json
    │   node_modules\
    │   firebase-debug.1.log                          ← 🟢 Log de Firebase (eliminable)
    │
    └── notas\                                        ★ NIVEL 2 — PROYECTO FLUTTER REAL
        │   pubspec.yaml                              ← ✅ Aquí está el proyecto
        │   .gitignore                                ← Duplicado del de NIVEL 1
        │   lib/                                      ← Código fuente
        │   android/
        │   ios/
        │   assets/
        │   ├── icon.png
        │   └── icon_foreground.png
        │   build/                                    ← 🟡 Cache de compilación
        │   docs/                                     ← Documentación
        │   linux/
        │   macos/
        │   web/
        │   windows/
        │   .dart_tool/
        │   .idea/
        │
        └── notas/                                    ★ NIVEL 3 — CARPETA FANTASMA
            └── android/                              ← 🟠 Solo tiene android/app/
                └── app/                              ← Parece un residuo de build o copy
```

### Resumen de niveles

| Nivel | Ruta | Contenido | ¿Necesario? |
|---|---|---|---|
| 0 | `Desktop/notas/` | Vacío | ❌ No |
| 1 | `Desktop/notas/notas/` | `.git`, `.venv`, `.vscode`, `build.bat` | ⚠️ Parcialmente |
| 2 | `Desktop/notas/notas/notas/` | Flutter project real | ✅ Sí |
| 3 | `Desktop/notas/notas/notas/notas/` | Solo `android/app/` | ❌ No |

### Git

- **Repositorio Git en**: `C:\Users\david\Desktop\notas\notas\` (NIVEL 1)
- **Proyecto Flutter en**: `C:\Users\david\Desktop\notas\notas\notas\` (NIVEL 2)

⚠️ **El repo Git está 1 nivel arriba del proyecto Flutter.** Esto causa:
- Las rutas en `.gitignore` usan `notas/` como prefijo (ej: `notas/build/`)
- El historial de Git incluye archivos del nivel 1 (`.venv/`, `node_modules/`, etc.)
- Compartir el repo requiere entender la estructura anidada

---

## 3. Problemas Encontrados

### 🔴 P-01: Anidamiento triple `notas/notas/notas/`

**Severidad**: Alta
**Descripción**: Existen 3-4 niveles de carpeta `notas`:
- `notas/` (raíz escritorio)
- `notas/notas/` (git repo)
- `notas/notas/notas/` (Flutter project)
- `notas/notas/notas/notas/` (residuo con solo android/)

**Impacto**:
- VS Code se abre en el nivel incorrecto
- Las rutas de importación son confusas
- `build.bat` apunta a ruta fija y podría romperse

### 🔴 P-02: Carpeta fantasma `notas/` dentro del Flutter project

**Severidad**: Alta
**Descripción**: Dentro del proyecto Flutter (`notas/notas/notas/`) existe una subcarpeta `notas/` que contiene solo `android/app/`.
**Impacto**:
- Ocupa espacio innecesario (~50-100MB probablemente)
- Podría confundir a herramientas de build
- No está declarada en pubspec.yaml

### 🟡 P-03: Git repo en nivel incorrecto

**Severidad**: Media
**Descripción**: El repo `.git` está en `notas/notas/` (NIVEL 1), no en `notas/notas/notas/` (NIVEL 2) donde está el pubspec.yaml.
**Impacto**:
- Al clonar el repo, no se puede ejecutar `flutter pub get` inmediatamente
- El `.gitignore` tiene que usar rutas relativas extrañas
- `node_modules/` y `.venv/` están trackeados/sucios en Git

### 🟡 P-04: Python venv sin proyecto asociado

**Severidad**: Media
**Descripción**: Existe `.venv/` (14MB) en NIVEL 1 pero NO hay ningún archivo de proyecto Python (`requirements.txt`, `setup.py`, `pyproject.toml`, `Pipfile`).
**Causa probable**: VS Code detectó el folder `.venv/` y activa automáticamente el entorno virtual al abrir el workspace. Es un venv huérfano.
**Impacto**:
- Activa Python innecesariamente cada vez que se abre VS Code
- 14MB de espacio ocupado sin propósito
- `.venv/` está siendo versionado por Git si no está en `.gitignore`

### 🟡 P-05: VS Code sin configuración Flutter/Dart

**Severidad**: Media
**Descripción**: `.vscode/settings.json` solo contiene:
```json
{ "java.configuration.updateBuildConfiguration": "interactive" }
```
No hay configuración para:
- Flutter (no `flutterSdkPath`)
- Dart (no `analysisExcludedFolders`)
- Python (no `python.defaultInterpreterPath`)
- Formateo (no `editor.formatOnSave`)
- No hay `launch.json` ni `tasks.json`

**Impacto**: La experiencia de desarrollo en VS Code no está optimizada para Flutter.

### 🟢 P-06: .gitignore duplicado

**Severidad**: Baja
**Descripción**: Hay `.gitignore` en NIVEL 1 y otro en NIVEL 2 (proyecto Flutter). Ambos son casi idénticos.
**Impacto**: Mantenimiento duplicado, confusión sobre cuál prevalece.

### 🟢 P-07: Log de Firebase en el repo

**Severidad**: Baja
**Descripción**: `firebase-debug.1.log` en NIVEL 1. Ya está ignorado por `.gitignore` (patrón `*.log`).
**Impacto**: Solo ocupa espacio local. No debería estar en el repo.

### 🟢 P-08: Assets mínimos sin usar

**Severidad**: Baja
**Descripción**: Solo 2 assets: `icon.png` (1.9KB) e `icon_foreground.png` (2.3KB). No hay fuentes personalizadas, imágenes de interfaz, ni placeholders.
**Impacto**: Bajo. Pero podría faltar un placeholder para empty states o iconos de la app si se necesitan.

---

## 4. Análisis Detallado por Capa

### 4.1 Estructura Física

| Item | Encontrado | Esperado |
|---|---|---|
| Niveles de anidamiento | 4 (`notas/notas/notas/notas/`) | 1 (`mi-proyecto/`) |
| Proyecto Flutter | Nivel 2 | Nivel 1 |
| Carpeta fantasma | `notas/notas/notas/notas/android/` | No debe existir |
| build.bat funcional | ✅ Sí | ✅ |

### 4.2 Proyecto Flutter

| Item | Estado |
|---|---|
| `pubspec.yaml` | ✅ Encontrado en Nivel 2 |
| `flutter analyze lib/` | ✅ **No issues found** |
| `assets/` | ✅ 2 assets, declarados en pubspec |
| `android/` | ✅ Configuración completa |
| `ios/` | ✅ Configuración completa |
| `linux/` | ✅ Generado por defecto |
| `macos/` | ✅ Generado por defecto |
| `web/` | ✅ Generado por defecto |
| `windows/` | ✅ Generado por defecto |
| `test/` | ❌ **No existe** — sin tests unitarios |
| `fonts/` | ❌ No existe |

### 4.3 VS Code

| Archivo | Estado | Contenido |
|---|---|---|
| `.vscode/settings.json` | ✅ Existe | Solo `java.configuration.updateBuildConfiguration` |
| `.vscode/launch.json` | ❌ No existe | — |
| `.vscode/tasks.json` | ❌ No existe | — |
| Workspace file (`.code-workspace`) | ❌ No existe | — |

**¿Por qué se activa el venv de Python?**
VS Code tiene una característica que auto-activa entornos virtuales (`"python.terminal.activateEnvironment": true`, por defecto). Al abrir la carpeta `notas/notas/` (NIVEL 1), VS Code detecta `.venv/` y activa el entorno automáticamente. No hay una configuración explícita que lo haga.

### 4.4 Python

| Elemento | Estado |
|---|---|
| `.venv/` | ✅ Existe (14MB) |
| `requirements.txt` | ❌ No existe |
| `setup.py` | ❌ No existe |
| `pyproject.toml` | ❌ No existe |
| `Pipfile` | ❌ No existe |
| Código Python | ❌ Ninguno |

**Conclusión**: El `.venv/` es un entorno huérfano. Probablemente fue creado con `python -m venv .venv` para probar algo y nunca se limpió. Pertenece a la categoría "basura técnica".

### 4.5 Git

| Elemento | Estado |
|---|---|
| Repo root | `notas/notas/` (NIVEL 1) |
| Último commit | Branch `el-camino-a-la-play-store`, 3 commits ahead |
| `.gitignore` (Nivel 1) | Ignora `notas/build/`, `notas/android/`, `notas/ios/`, etc. ✅ |
| `.gitignore` (Nivel 2) | Ignora `android/`, `ios/`, etc. (ruta directa) |
| Archivos no trackeados | Varios en `notas/notas/notas/` (docs/, nul, setup_android.sh, etc.) |
| `.venv/` en .gitignore | ✅ Ignorado por `.aider*` pattern? No parece estar explícitamente ignorado |

### 4.6 Recursos y Assets

| Asset | Tamaño | ¿Usado? |
|---|---|---|
| `assets/icon.png` | 1.9KB | ✅ En pubspec.yaml (`flutter_launcher_icons`) |
| `assets/icon_foreground.png` | 2.3KB | ✅ En pubspec.yaml (adaptive icon) |
| `docs/` | Varios | ✅ Documentación técnica |
| `nul` | ? | ❌ **Archivo misterioso** — no debería existir |
| `setup_android.sh` | ? | ❌ Script para Android, no ejecutable en Windows |
| `SYNC_ENGINE.md` | ? | ✅ Documentación |

### 4.7 Dependencias

| Paquete | Versión | ¿Se usa? | Notas |
|---|---|---|---|
| `sqflite` | ^2.4.2 | ✅ SQLite local | Core |
| `path` | ^1.9.1 | ✅ Rutas de archivos | Core |
| `intl` | ^0.20.2 | ✅ Formato de fechas | Core |
| `share_plus` | ^10.1.4 | ✅ Compartir notas | Core |
| `screenshot` | ^3.0.0 | ✅ Captura para compartir | Core |
| `path_provider` | ^2.1.5 | ✅ Rutas de archivos | Core |
| `cupertino_icons` | ^1.0.8 | ✅ Iconos iOS | Core |
| `shared_preferences` | ^2.3.5 | ✅ Persistencia de tema | Core |
| `firebase_core` | ^3.10.0 | ✅ Firebase init | Core |
| `firebase_auth` | ^5.4.0 | ✅ Autenticación | Core |
| `cloud_firestore` | ^5.6.0 | ✅ Sincronización cloud | Core |
| `google_sign_in` | ^6.2.2 | ✅ Google Sign-In | Core |
| `qr_flutter` | ^4.1.0 | ✅ Generar QR | Core |
| `mobile_scanner` | ^6.0.2 | ✅ Escanear QR | Core |
| `crypto` | ^3.0.6 | ✅ Hash de contenido | Core |
| `flutter_launcher_icons` | ^0.14.3 | ✅ Solo dev | Herramienta de build |

**Conclusión**: No hay dependencias muertas. Todos los paquetes son utilizados activamente.

---

## 5. Riesgos y Referencias Rotas

### Riesgos antes de mover carpetas

| Riesgo | Descripción | Gravedad |
|---|---|---|
| **R-01**: `build.bat` ruta fija | Apunta a `notas\notas\notas`. Si se mueve el proyecto, hay que actualizarlo. | 🟡 Media |
| **R-02**: VS Code workspace | Si se mueve la raíz del proyecto, VS Code perderá la configuración del workspace. | 🟡 Media |
| **R-03**: Git history | Mover el `.git` a otro nivel puede romper el historial si no se hace con `git filter-branch` o similar. | 🟠 Alta |
| **R-04**: Rutas en imports Dart | Los imports relativos (`../models/note.dart`) son relativos al archivo Dart, no al proyecto. **No se rompen** al mover la carpeta raíz. | 🟢 Baja |
| **R-05**: Firebase config | `google-services.json` y `GoogleService-Info.plist` están en `android/` e `ios/` respectivamente. Se mueven con esas carpetas. | 🟢 Baja |
| **R-06**: Assets path | `pubspec.yaml` usa `assets/icon.png` (ruta relativa al proyecto). Se mueve con el proyecto. | 🟢 Baja |
| **R-07**: `.venv/` path | Python no tiene nada que ver con el proyecto. Eliminarlo no afecta nada. | 🟢 Baja |
| **R-08**: `node_modules/` y `package.json` | Solo usado para `pngjs` (creación de iconos). No relacionado con Flutter. | 🟢 Baja |

### Lo que NO se rompe al mover

- ✅ Todos los imports de Dart (son relativos a cada archivo)
- ✅ Las rutas de Firebase (`google-services.json`, `GoogleService-Info.plist`)
- ✅ Los assets declarados en pubspec.yaml
- ✅ Las rutas de Android (`android/app/build.gradle`)
- ✅ Las rutas de iOS (`ios/Runner/Info.plist`)

---

## 6. Recomendación de Estructura Profesional

### Estructura objetivo (estándar Flutter)

```
C:\Users\david\Desktop\notas-app\                    ← Nueva raíz (o renombrar)
├── .git\                                             ← Git se mueve aquí
├── .vscode\
│   ├── settings.json                                ← Configuración Flutter/Dart
│   ├── launch.json                                  ← Para debugging
│   └── tasks.json                                   ← Para tareas de build
├── lib\                                              ← Código fuente
│   ├── main.dart
│   ├── database\
│   ├── models\
│   ├── screens\
│   ├── services\
│   ├── theme\
│   └── widgets\
├── assets\
│   ├── icon.png
│   └── icon_foreground.png
├── android\
├── ios\
├── linux\
├── macos\
├── web\
├── windows\
├── test\                                             ← Crear (vacío inicialmente)
├── docs\                                             ← Documentación
├── pubspec.yaml
├── .gitignore
├── build.bat                                         ← Actualizado (cd simple)
├── PRIVACY_POLICY.md
├── README.md
└── SYNC_ENGINE.md
```

### ¿Qué hacer con los archivos del Nivel 1?

| Archivo | Destino |
|---|---|
| `.venv/` | 🗑️ **Eliminar** (no hay proyecto Python) |
| `node_modules/` | 🗑️ **Eliminar** (solo para pngjs, reinstalar si se necesita) |
| `package.json` | 📦 **Conservar** (para pngjs/creación de iconos) pero mover a raíz |
| `package-lock.json` | 📦 Mover con package.json |
| `build.bat` | 📝 **Actualizar** ruta y mover a raíz |
| `firebase-debug.1.log` | 🗑️ **Eliminar** (log temporal) |
| `.aider.*` | 🗑️ **Eliminar** (herramienta externa) |
| `.vscode/` | 📦 **Mover** a raíz y actualizar settings.json |

### ¿Qué hacer con los archivos fantasma?

| Ruta | Acción |
|---|---|
| `notas/notas/notas/notas/` (Nivel 3) | 🗑️ **Eliminar completo** (residuo con android/) |
| `notas/notas/notas/nul` | 🗑️ **Eliminar** (archivo misterioso) |
| `notas/notas/notas/setup_android.sh` | 📦 Conservar o mover a `scripts/` |

---

## 7. Plan de Migración Paso a Paso

### Fase 0: Preparación (5 min)
- [ ] Hacer backup completo del proyecto
- [ ] Asegurar que `git status` está limpio o commitear cambios pendientes
- [ ] Verificar que `flutter analyze` pase sin errores (✅ ya verificado)

### Fase 1: Limpieza de residuos (5 min)
- [ ] Eliminar `notas/notas/notas/notas/` (carpeta fantasma nivel 3)
- [ ] Eliminar `notas/notas/notas/nul`
- [ ] Eliminar `notas/notas/firebase-debug.1.log`
- [ ] Eliminar `notas/notas/.venv/`
- [ ] Eliminar `notas/notas/node_modules/`
- [ ] Eliminar archivos `.aider.*`

**Riesgo**: 🟢 Bajo. Nada de esto es necesario para el proyecto.

### Fase 2: Reubicación del proyecto Flutter (10 min)
- [ ] Mover todo el contenido de `notas/notas/notas/` a `notas/` (NIVEL 1 → junto al `.git`)
  - `lib/`, `android/`, `ios/`, `assets/`, `docs/`, `linux/`, `macos/`, `web/`, `windows/`
  - `pubspec.yaml`, `.gitignore` (el del nivel 2 reemplaza al del nivel 1)
  - `PRIVACY_POLICY.md`, `README.md`, `SYNC_ENGINE.md`
- [ ] Verificar que `flutter pub get` funciona
- [ ] Verificar que `flutter analyze` sigue sin errores
- [ ] Verificar que `flutter build apk --debug` funciona

**Riesgo**: 🟡 Medio. Las rutas relativas de Dart NO se rompen. Pero hay que verificar el `.gitignore` y `build.bat`.

### Fase 3: Actualizar configuraciones (10 min)
- [ ] Actualizar `build.bat`: cambiar `cd /d "c:\Users\david\Desktop\notas\notas\notas"` a `cd /d "c:\Users\david\Desktop\notas\notas"`
- [ ] Actualizar `.vscode/settings.json` con configuración Flutter/Dart:
  ```json
  {
    "dart.flutterSdkPath": "...",
    "editor.formatOnSave": true,
    "editor.codeActionsOnSave": { "source.fixAll": "explicit" },
    "files.exclude": {
      "**/.dart_tool": true,
      "**/build": true,
      "**/.pub-cache": true
    }
  }
  ```
- [ ] Unificar `.gitignore` (usar el del Nivel 2 que es más completo)
- [ ] Agregar `.venv/` y `node_modules/` al `.gitignore`

**Riesgo**: 🟢 Bajo. Solo archivos de configuración.

### Fase 4: Post-migración (10 min)
- [ ] Ejecutar `flutter clean`
- [ ] Ejecutar `flutter pub get`
- [ ] Ejecutar `flutter analyze`
- [ ] Ejecutar `flutter build apk --debug` para verificar build completo
- [ ] Abrir VS Code en la nueva raíz y verificar que no aparece el venv
- [ ] Commit de los cambios

**Riesgo**: 🟢 Bajo.

---

## 8. Estimación de Tiempo y Riesgo

### Tiempo total estimado: ~30-40 minutos

| Fase | Tiempo | Riesgo |
|---|---|---|
| Fase 0: Preparación | 5 min | 🟢 Bajo |
| Fase 1: Limpieza | 5 min | 🟢 Bajo |
| Fase 2: Reubicación | 10 min | 🟡 Medio |
| Fase 3: Configuraciones | 10 min | 🟢 Bajo |
| Fase 4: Post-migración | 10 min | 🟢 Bajo |

### Riesgo global: 🟡 Medio-Bajo

**El riesgo principal** es la Fase 2 (mover los archivos del proyecto Flutter al nivel del `.git`). Si se hace con cuidado y se verifica cada paso (`flutter pub get`, `flutter analyze`, `flutter build`), el riesgo es manejable.

**Lo que no representa riesgo:**
- ❌ Los imports de Dart (rutas relativas a cada archivo)
- ❌ Las configuraciones de Firebase (google-services.json está en android/)
- ❌ Los assets (rutas relativas a pubspec.yaml)
- ❌ Los iconos (declarados en pubspec.yaml)

---

## Apéndice A: Comandos de Verificación

```bash
# Verificar que el proyecto Flutter compila
cd /c/Users/david/Desktop/notas/notas/notas
flutter analyze           # ✅ No issues found
flutter pub get           # ✅ Resuelve dependencias
flutter build apk --debug # ✅ (verificar después de migración)

# Verificar estado de Git
cd /c/Users/david/Desktop/notas/notas
git status
git log --oneline -5

# Verificar estructura final esperada
cd /c/Users/david/Desktop/notas/notas
ls -la
# Debería mostrar: .git/ lib/ android/ ios/ assets/ pubspec.yaml ...
```

---

## Apéndice B: Archivos a Conservar vs Eliminar

### ✅ Conservar (mover a raíz)
| Archivo | Ruta actual |
|---|---|
| `lib/` | `notas/notas/notas/lib/` |
| `android/` | `notas/notas/notas/android/` |
| `ios/` | `notas/notas/notas/ios/` |
| `assets/` | `notas/notas/notas/assets/` |
| `docs/` | `notas/notas/notas/docs/` |
| `pubspec.yaml` | `notas/notas/notas/pubspec.yaml` |
| `.gitignore` (Nivel 2) | `notas/notas/notas/.gitignore` |
| `build.bat` (actualizar ruta) | `notas/notas/build.bat` |
| `package.json` | `notas/notas/package.json` |

### 🗑️ Eliminar
| Archivo | Razón |
|---|---|
| `notas/notas/notas/notas/` | Residuo, solo tiene android/ |
| `notas/notas/notas/nul` | Archivo misterioso |
| `notas/notas/firebase-debug.1.log` | Log temporal |
| `notas/notas/.venv/` | Python venv huérfano |
| `notas/notas/node_modules/` | Node deps (pngjs, reinstalar si necesario) |
| `notas/notas/.aider.*` | Cache de herramienta externa |

---

> ⏸️ **Este documento está pendiente de aprobación. NO ejecutar cambios hasta revisión conjunta.**
