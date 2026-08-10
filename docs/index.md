# Documentación del Proyecto — Notas (Mis Apuntes)

**Versión:** 1.0.0+1  
**Plataforma:** Android / iOS (Flutter)  
**Estado:** En desarrollo activo  
**SDK:** Dart ^3.9.0 / Flutter

---

## Descripción General

Aplicación móvil para crear, editar, leer y compartir apuntes de texto. Ofrece experiencia moderna con Material Design 3, múltiples temas de color, sincronización opcional con Firebase y un innovador modo "reproductor de texto" tipo marquesina.

### Funcionalidades principales

- ✍️ Creación y edición de notas con título y contenido extenso
- 🔍 Búsqueda en tiempo real sobre título y contenido
- 📌 Anclar notas favoritas (sistema de "pinned")
- 🎨 8 temas de color personalizables
- 📤 Compartir notas como imagen PNG
- 🎬 Note Player — reproductor tipo marquesina para leer textos en horizontal
- 📋 Pegar texto desde el portapapeles con soporte de deshacer
- 🔐 Autenticación por correo/contraseña o Google Sign-In
- ☁️ Sincronización opcional con Firebase Firestore (offline-first)
- 📱 Recepción de texto compartido desde otras aplicaciones

---

## Documentación (por sección)

| Sección | Descripción |
|---|---|
| [Arquitectura](arquitectura.md) | Estructura del proyecto, patrones, capas |
| [Pantallas](pantallas.md) | Descripción detallada de cada pantalla y flujo de navegación |
| [Avatar de Notas](avatar-notas-home.md) | Rediseño de tarjetas con avatar, animaciones y pin integrado |
| [Procedimientos Técnicos](procedimientos-tecnicos.md) | Sincronización SQLite/Firebase, autenticación, manejo de datos |
| [Temas Visuales](temas-visuales.md) | Sistema de colores, Material Design 3, estilo UI/UX |
| [Modelo de Datos](modelo-de-datos.md) | Modelo Note, esquema SQLite, Firestore, migraciones |
| [Fix Teclado Editor](fix-teclado-editor.md) | ✅ Diagnóstico y solución del teclado — verificado en emulador |
| [Problemas Conocidos](problemas-conocidos.md) | Issues críticos, UX y técnicos documentados |
| [Guía de Desarrollo](guia-desarrollo.md) | Cómo compilar, configurar Firebase, reglas de seguridad |
| [Fix Autoguardado](auditorias/arreglo-autoguardado-editor.md) | ✅ Arreglo del autoguardado, contentHash, indicador visual |

---

## Tecnologías (stack principal)

| Tecnología | Propósito |
|---|---|
| Flutter / Dart | Framework de UI multiplataforma |
| SQLite (sqflite) | Base de datos local offline |
| Firebase Auth | Autenticación de usuarios |
| Cloud Firestore | Base de datos en la nube |
| Google Sign-In | Inicio de sesión con Google |
| SharedPreferences | Preferencias locales (tema de color) |
| share_plus + screenshot | Compartir notas como imagen |

Ver [dependencias completas en pubspec.yaml](../pubspec.yaml).

---

## Estado del Proyecto

### ✅ Completado

- [x] Creación y edición de notas
- [x] Búsqueda en tiempo real
- [x] Anclar notas favoritas
- [x] Avatar de nota con color determinístico (primera letra, Material Design 3)
- [x] Animación de rebote al fijar/desfijar
- [x] Indicador 📌 superpuesto en avatar
- [x] 8 temas de color con persistencia
- [x] Autenticación (email + Google)
- [x] Sincronización Firebase (offline-first)
- [x] Compartir notas como imagen PNG
- [x] Note Player (marquesina horizontal)
- [x] Texto compartido desde otras apps
- [x] Auto-numeración de títulos
- [x] Scroll persistente en HomePage
- [x] Guardado instantáneo (SQLite primero)
- [x] Historial de deshacer para pegados

### ✅ Completado (Nuevo)

- [x] **Live Notes Engine — Fase 1** — Motor desacoplado de análisis inteligente de notas
  - [x] ShoppingDetector: detecta productos con precios en formato simple
  - [x] ShoppingSummaryCard: tarjeta MD3 con fade+slide, debounce 300ms
  - [x] Arquitectura extensible para futuros detectores (calculadora, checklist, fechas, IA)

### ✅ Completado (Nuevo — Live Notes Fase 2)

- [x] **ChecklistDetector** — Detección explícita (`[ ]`, `☐`, `-`) E implícita (lenguaje natural, ej: "hacer ejercicio")
- [x] **NumberedListDetector** — Listas numeradas (1., a), I.)
- [x] **InteractiveChecklist** — Widget compartido con checkboxes táctiles armonizados
- [x] **Checkboxes inline en Reader** — Items renderizados con checkbox + texto seleccionable, toggle con auto-guardado
- [x] **Fixes Reader**: Items implícitos visibles, no desaparecen al marcar, toggle funcional
- [x] **Indicador visual de auto-save** — Puntito azul → checkmark ✅ → desaparece
- [ ] **Más detectores:** CalculatorDetector, ContactDetector, DateDetector

### ✅ Completado (Nuevo — Mejoras de Login)

- [x] **Overlay modal de carga** a pantalla completa durante la autenticación (único indicador, bloquea la UI, evita doble tap)
- [x] **Mensajes de error en español** vía `AuthService.mapAuthError()` (códigos de Firebase traducidos)
- [x] **Cancelar el picker de Google no muestra error**
- [x] **Auth gate** en `main.dart`: auto-login con sesión persistente y vuelta al login al cerrar sesión
- [x] **Pre-calentamiento** (`AuthService.warmUp()`) + instancia única de `GoogleSignIn` para acelerar el primer toque
- [x] **Navegación inmediata sin parpadeo** tras autenticarse

### 🔄 En Progreso / Planificado

- [ ] Modo oscuro
- [ ] Indicador visual de estado de sincronización
- [ ] Paginación para muchas notas
- [ ] Tamaño de letra persistente
- [ ] Mejor manejo de conflictos de sincronización
- [ ] Live Notes — Fase 3: CalculatorDetector, DateDetector, OCRDetector

### 📋 Pendiente para Play Store

- [ ] Política de privacidad actualizada
- [ ] Icono de app configurado
- [ ] Pruebas exhaustivas en múltiples dispositivos
- [ ] Optimización de rendimiento

---

*Documentación generada el 6 de julio de 2026.*
