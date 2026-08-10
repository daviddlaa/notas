import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'database/database_helper.dart';
import 'screens/home_page.dart';
import 'screens/login_page.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Firebase (no crítico - la app funciona offline sin cloud)
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('⚠️ Firebase no disponible: $e. La app funcionará en modo local.');
  }

  // Firebase App Check: verifica que las llamadas a Firestore provienen
  // de una instancia real de la app.
  // - Debug: usa el proveedor "debug" (emite un debug token para registrar
  //   en la consola, evita que Play Integrity bloquee builds de desarrollo).
  // - Release: usa Play Integrity con el keystore de release registrado.
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (e) {
    debugPrint('⚠️ App Check no disponible: $e');
  }

  await DatabaseHelper.instance.database;

  // Cargar preferencias guardadas
  final prefs = await SharedPreferences.getInstance();
  final colorIndex =
      prefs.getInt('colorIndex') ?? AppTheme.getDefaultColorIndex();
  AppTheme.currentColorIndex = colorIndex;

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Inicializar el timer de sincronización periódica
  _startPeriodicSync();

  runApp(NotesApp(initialColorIndex: colorIndex));
}

/// Timer periódico que intenta sincronizar notas pendientes cada 60 segundos.
/// Solo ejecuta si hay usuario autenticado. No bloquea la UI.
Timer? _syncTimer;
void _startPeriodicSync() {
  _syncTimer?.cancel();
  _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // Solo sincronizar si hay sesión
    try {
      await StorageService.syncPendingNotes();
    } catch (_) {
      // Silencioso: los errores ya se registran internamente
    }
  });
}

class NotesApp extends StatefulWidget {
  final int initialColorIndex;

  const NotesApp({super.key, required this.initialColorIndex});

  @override
  State<NotesApp> createState() => _NotesAppState();
}

class _NotesAppState extends State<NotesApp> {
  late int _currentColorIndex;
  User? _user;
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    _currentColorIndex = widget.initialColorIndex;

    // Auth gate: si ya hay sesión activa (o se inicia sesión), se muestra
    // HomePage directamente; si no, LoginPage. También redirige de vuelta
    // al login al cerrar sesión.
    _authSub = AuthService.authStateChanges.listen((user) {
      if (mounted) {
        setState(() {
          _user = user;
        });
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _changeColor(int index) async {
    AppTheme.currentColorIndex = index;
    setState(() {
      _currentColorIndex = index;
    });
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('colorIndex', index);
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = AppTheme.themeColors[_currentColorIndex].color;

    return MaterialApp(
      title: 'Notas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getTheme(currentColor),
      home: _user != null
          ? HomePage(onColorChanged: _changeColor, user: _user)
          : LoginPage(onColorChanged: _changeColor),
    );
  }
}
