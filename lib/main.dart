import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'database/database_helper.dart';
import 'screens/home_page.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;

  // Cargar preferencias guardadas
  final prefs = await SharedPreferences.getInstance();
  final colorIndex =
      prefs.getInt('colorIndex') ?? AppTheme.getDefaultColorIndex();
  final fontIndex = prefs.getInt('fontIndex') ?? AppTheme.getDefaultFontIndex();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  runApp(NotesApp(initialColorIndex: colorIndex, initialFontIndex: fontIndex));
}

class NotesApp extends StatefulWidget {
  final int initialColorIndex;
  final int initialFontIndex;

  const NotesApp({
    super.key,
    required this.initialColorIndex,
    required this.initialFontIndex,
  });

  @override
  State<NotesApp> createState() => _NotesAppState();
}

class _NotesAppState extends State<NotesApp> {
  late int _currentColorIndex;
  late int _currentFontIndex;

  @override
  void initState() {
    super.initState();
    _currentColorIndex = widget.initialColorIndex;
    _currentFontIndex = widget.initialFontIndex;
  }

  Future<void> _changeColor(int index) async {
    setState(() {
      _currentColorIndex = index;
    });
    // Guardar preferencia
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('colorIndex', index);
  }

  Future<void> _changeFont(int index) async {
    setState(() {
      _currentFontIndex = index;
    });
    // Guardar preferencia
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('fontIndex', index);
  }

  @override
  Widget build(BuildContext context) {
    final currentColor = AppTheme.themeColors[_currentColorIndex].color;

    return MaterialApp(
      title: 'Notas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getTheme(currentColor, _currentFontIndex),
      home: HomePage(
        currentColorIndex: _currentColorIndex,
        currentFontIndex: _currentFontIndex,
        onColorChanged: _changeColor,
        onFontChanged: _changeFont,
      ),
    );
  }
}
