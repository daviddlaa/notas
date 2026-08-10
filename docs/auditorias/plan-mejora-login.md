# Plan de Mejora — Login (Auditoría y Correcciones)

**Fecha:** 9 de agosto de 2026  
**Alcance:** `lib/screens/login_page.dart`, `lib/services/auth_service.dart`, `lib/main.dart`, `lib/screens/home_page.dart`

---

## 1. Problema reportado

1. **Teléfono real:** al tocar "Continuar con Google" la app parece congelada; tarda varios segundos sin ningún indicador de carga (aunque al final entra).
2. **Emulador:** tras unos cambios en la configuración de Firebase, el login no permite entrar, incluso con una cuenta de Google ya iniciada en el emulador.

---

## 2. Auditoría del código

### 2.1 Falta de feedback visual en el botón de Google

- `_handleGoogleSignIn()` activaba `_isLoading`, pero el botón de Google solo deshabilitaba el tap. El único `CircularProgressIndicator` estaba en el botón del formulario de email. → **Sin spinner en Google.**

### 2.2 Errores "tragados" por `AuthService`

- `signInWithGoogle()`, `signInWithEmail()` y `signUpWithEmail()` hacían `catch (e) { print(...); return null; }`. El **código real de Firebase se perdía** y la UI solo mostraba mensajes genéricos ("Error al iniciar sesión con Google", "Correo o contraseña incorrectos").
- Los bloques `catch (e)` de `_handleAuth`/`_handleGoogleSignIn` eran código muerto: `AuthService` nunca lanzaba excepciones.
- No se distinguía entre **cancelar** el picker de Google (no es error) y un **fallo real**.
- El scope `https://www.googleapis.com/auth/plus.login` está deprecado y añadía peticiones innecesarias.

### 2.3 Causas probables del fallo en emulador

| Causa | Detalle | Cómo verificarla |
|---|---|---|
| **SHA-1 del keystore** | Google Sign-In en build debug usa el `~/.android/debug.keystore`. Si su fingerprint no está registrado en Firebase Console, falla con error código 10 (DEVELOPER_ERROR) en logcat. | `keytool -list -v -keystore ~/.android/debug.keystore -storepass android \| grep SHA1` |
| **App Check en debug** | `main.dart` activa App Check con `AndroidProvider.debug`. Si App Check está *enforced* en la consola y el *debug token* del emulador no está registrado, las llamadas de Auth se bloquean. | Logcat: buscar `App Check debug token: <token>`; registrarlo en Console. |
| **`too-many-requests`** | Firebase Auth bloquea temporalmente tras varios intentos fallidos. Antes no se mostraba (error tragado). | Ahora se muestra el mensaje mapeado. |
| **`account-exists-with-different-credential`** | Si el email ya existe con email/contraseña, el intento con Google falla y requiere el flujo de vinculación. | Ahora se muestra el mensaje mapeado. |

---

## 3. Cambios implementados (Fase 1 + Fase 3)

### 3.1 `lib/services/auth_service.dart`

- `signInWithGoogle()`, `signInWithEmail()`, `signUpWithEmail()` ahora **propagan las excepciones** reales (`FirebaseAuthException`, `PlatformException`) en lugar de tragarlas.
- El flujo de Google **retorna `null` solo si el usuario cancela** el picker (o si Firebase no está disponible); no es un error.
- Se eliminó el scope deprecado `plus.login`; ahora solo `['email']`.
- Nuevo `AuthService.mapAuthError(error)` que traduce códigos de Firebase a mensajes en español (`invalid-email`, `wrong-password`, `too-many-requests`, `network-request-failed`, `account-exists-with-different-credential`, etc.).
- Nuevo getter público `AuthService.firebaseAvailable`.

### 3.2 `lib/screens/login_page.dart`

- **Spinner + "Conectando…"** en el botón "Continuar con Google" mientras carga (`_isGoogleLoading`).
- Los errores se muestran con `AuthService.mapAuthError()`.
- Cancelar el picker de Google ya **no muestra error**.
- Se eliminó la navegación manual a HomePage (la maneja el auth gate).

### 3.3 `lib/main.dart` — Auth gate (auto-login)

- `_NotesAppState` escucha `AuthService.authStateChanges`.
- `home:` muestra `HomePage` si hay usuario autenticado, o `LoginPage` si no.
- Efecto: al abrir la app con sesión persistente entra directo a HomePage; al cerrar sesión vuelve al login automáticamente.

### 3.4 `lib/screens/home_page.dart`

- Al cerrar sesión ya no se navega manualmente a `LoginPage`; lo hace el auth gate.

### 3.5 Mejoras de percepción y velocidad (v2)

- **Overlay modal a pantalla completa** durante la autenticación: cubre toda la UI con un card de carga ("Conectando…", "Iniciando sesión…", "Registrando…"), bloquea el doble tap y evita toques accidentales mientras vuelve el picker de Google. Es el **único** indicador de carga (se retiraron los spinners de los botones para evitar redundancia).
- **Pre-calentamiento** (`AuthService.warmUp()` en `initState`): se reutiliza una instancia única de `GoogleSignIn` y se toca el plugin al iniciar la pantalla, acelerando el primer toque.
- **Navegación inmediata sin parpadeo**: el auth gate de `main.dart` navega a HomePage en cuanto el usuario vuelve de Firebase; además, con `_didSucceed` ya no se resetea el estado de carga antes de desmontar la pantalla, eliminando el flash del botón.

---

## 4. Fase 2 — Pasos manuales en Firebase Console (para resolver el emulador)

### 4.1 Registrar el SHA-1 del keystore debug

```bash
keytool -list -v -keystore ~/.android/debug.keystore -storepass android | grep SHA1
```

Copiar el **SHA1 (sin los dos puntos, minúsculas)** y verificar que coincide con el fingerprint del Android OAuth client (`google-services.json` → `client_info` → `oauth_client` tipo 1). Si no coincide, en la consola:

1. Firebase Console → proyecto **notas-app-new** → ⚙️ Ajustes del proyecto → Tus apps.
2. En la app Android `com.abacosoluciones.notas` → Añadir huella digital → pegar el SHA1 → Guardar.
3. También en **Build → Authentication → Sign-in method → Google**: confirmar/añadir el SHA1.
4. Si cambiaste de máquina o regeneraste keystores, repite con el keystore de release.

### 4.2 Registrar el debug token de App Check

1. Instalar la app en el emulador (build debug) y ejecutar `adb logcat`:
   ```bash
   adb logcat -s FirebaseAppCheck
   ```
   Buscar: `App Check debug token: <TOKEN_HEX>`.
2. Firebase Console → Build → App Check → Apps → (menú ⋮ de la app) → **Manage debug tokens** → Añadir el token.
3. **Si no quieres usarlo en desarrollo:** en App Check → "Enforce" cambiar a **No enforce** mientras desarrollas.

> ⚠️ Con estos cambios, si vuelve a fallar, la pantalla de login **ya mostrará el error real** (p. ej. "Error de autenticación (unauthorized-domain)" o el mensaje mapeado correspondiente). Comparte ese mensaje para diagnosticar el siguiente paso.

### 4.3 Nota sobre cuentas duplicadas

Si el mismo email se creó primero con email/contraseña y luego se intenta con Google, el mensaje será "Ya existe una cuenta con este correo usando otro método de acceso." Eso es esperado por Firebase (una cuenta por email).

---

## 5. Verificación

- [ ] En teléfono real: tocar Google muestra overlay + spinner hasta entrar.
- [ ] En teléfono real: cancelar el picker de Google no muestra error y no se queda bloqueado.
- [ ] En emulador: tras registrar SHA-1 / debug token, el login con Google funciona y muestra el error real si falla.
- [ ] Con sesión activa: abrir la app entra directo a HomePage.
- [ ] Cerrar sesión: vuelve al login.
