// ignore_for_file: avoid_print

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  /// Verifica si Firebase está inicializado antes de usarlo
  static bool get _isFirebaseAvailable {
    try {
      Firebase.app();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Exposición pública de disponibilidad de Firebase (para la UI)
  static bool get firebaseAvailable => _isFirebaseAvailable;

  // Instancia única de GoogleSignIn, reutilizada entre llamadas y
  // pre-calentada en el warmUp() para acelerar el primer toque.
  static GoogleSignIn? _googleSignIn;
  static GoogleSignIn get _googleSignInInstance =>
      _googleSignIn ??= GoogleSignIn(scopes: ['email']);

  /// Pre-calienta los plugins de Google Sign-In y Firebase Auth para que
  /// el primer toque del botón responda más rápido.
  static Future<void> warmUp() async {
    if (!_isFirebaseAvailable) return;
    try {
      await _googleSignInInstance.isSignedIn();
    } catch (_) {
      // Silencioso: el warm-up no debe interferir con el login.
    }
  }

  /// Traduce un error de autenticación a un mensaje legible en español.
  static String mapAuthError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'El correo electrónico no es válido.';
        case 'invalid-credential':
        case 'wrong-password':
          return 'Correo o contraseña incorrectos.';
        case 'user-not-found':
          return 'No existe una cuenta con este correo.';
        case 'user-disabled':
          return 'Esta cuenta ha sido deshabilitada.';
        case 'too-many-requests':
          return 'Demasiados intentos. Espera un momento y vuelve a intentarlo.';
        case 'email-already-in-use':
          return 'Ya existe una cuenta con este correo.';
        case 'weak-password':
          return 'La contraseña debe tener al menos 6 caracteres.';
        case 'network-request-failed':
          return 'Sin conexión a internet. Revisa tu conexión y vuelve a intentarlo.';
        case 'operation-not-allowed':
          return 'Este método de inicio de sesión no está habilitado.';
        case 'account-exists-with-different-credential':
          return 'Ya existe una cuenta con este correo usando otro método de acceso. Inicia sesión con ese método.';
        case 'provider-already-linked':
          return 'La cuenta ya está vinculada a otro método de acceso.';
        case 'internal-error':
          return 'Error interno de autenticación. Vuelve a intentarlo.';
        default:
          return 'Error de autenticación (${error.code}).';
      }
    }
    if (error is PlatformException) {
      switch (error.code) {
        case 'network_error':
          return 'Sin conexión a internet. Revisa tu conexión y vuelve a intentarlo.';
        default:
          return 'Error al iniciar sesión (${error.code}).';
      }
    }
    return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  }

  // Obtener usuario actual
  static User? get currentUser {
    if (!_isFirebaseAvailable) return null;
    return FirebaseAuth.instance.currentUser;
  }

  // Stream de cambios de autenticación
  static Stream<User?> get authStateChanges {
    if (!_isFirebaseAvailable) {
      return const Stream.empty();
    }
    return FirebaseAuth.instance.authStateChanges();
  }

  // Iniciar sesión con Google (usando GoogleSignIn para Android/iOS)
  // Retorna null si el usuario cancela el flujo. Los errores reales
  // (FirebaseAuthException / PlatformException) se propagan a la UI.
  static Future<User?> signInWithGoogle() async {
    if (!_isFirebaseAvailable) return null;
    final GoogleSignIn googleSignIn = _googleSignInInstance;

    GoogleSignInAccount? googleUser;
    try {
      googleUser = await googleSignIn.signIn();
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_canceled' || e.code == 'cancelled') {
        return null; // El usuario canceló el picker de Google
      }
      rethrow;
    }

    if (googleUser == null) {
      // User cancelled the sign-in flow
      return null;
    }

    // Obtain the auth details from Google Sign In
    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    // Create a new credential
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    // Sign in to Firebase with the credential
    final UserCredential userCredential = await FirebaseAuth.instance
        .signInWithCredential(credential);
    return userCredential.user;
  }

  // Iniciar sesión con correo y contraseña
  static Future<User?> signInWithEmail(String email, String password) async {
    if (!_isFirebaseAvailable) return null;
    final userCredential = await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    return userCredential.user;
  }

  // Registrarse con correo y contraseña
  static Future<User?> signUpWithEmail(String email, String password) async {
    if (!_isFirebaseAvailable) return null;
    final userCredential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    return userCredential.user;
  }

  // Cerrar sesión
  static Future<void> signOut() async {
    if (!_isFirebaseAvailable) return;
    try {
      await FirebaseAuth.instance.signOut();
      // Also sign out from Google
      await _googleSignInInstance.signOut();
    } catch (e) {
      print('Error en signOut: $e');
    }
  }

  // Verificar si está autenticado
  static bool get isAuthenticated {
    if (!_isFirebaseAvailable) return false;
    return FirebaseAuth.instance.currentUser != null;
  }
}
