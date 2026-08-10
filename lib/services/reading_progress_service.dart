import 'package:shared_preferences/shared_preferences.dart';

/// Servicio de memoria de lectura.
///
/// Almacena la posición de scroll de cada nota usando SharedPreferences.
/// Formato de clave: `reading_progress_{noteId}` → valor double (offset en px).
///
/// Justificación de SharedPreferences frente a otras alternativas:
///
/// | Alternativa        | Decisión | Razón |
/// |--------------------|----------|-------|
/// | SharedPreferences  | ✅ USAR  | Ya integrado en la app (colorIndex). Sin migración. Sin nuevas dependencias. Clave-valor ideal para metadato por-nota. |
/// | SQLite (columna)   | ❌       | Requiere migración v5→v6, modificar Note, DatabaseHelper, StorageService. Invasivo. |
/// | SQLite (tabla nueva)| ❌      | Misma complejidad, nueva entidad para un simple double por-nota. |
/// | Hive               | ❌       | Nueva dependencia externa. Innecesario. |
///
/// Estrategia de guardado (eficiente):
/// - Cada ~300px de scroll (no cada pixel)
/// - Al salir de la pantalla (dispose)
/// - Cuando la app pasa a background (AppLifecycleState.pause)
class ReadingProgressService {
  ReadingProgressService._(); // Prevenir instanciación

  static const String _keyPrefix = 'reading_progress_';

  /// Distancia mínima de scroll para considerar cambio significativo.
  static const double significantChange = 300.0;

  /// Cache en memoria para evitar lecturas repetidas a SharedPreferences.
  static final Map<int, double> _cache = {};

  /// SharedPreferences lazy-inicializado.
  static SharedPreferences? _prefs;

  // ── Inicialización ──

  static Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── Guardado ──

  /// Guarda la posición de scroll de una nota.
  /// Solo persiste si el cambio es significativo respecto al último valor guardado.
  static Future<void> saveProgress(int noteId, double scrollOffset) async {
    if (noteId <= 0 || scrollOffset < 0) return;

    final prefs = await _instance;
    final key = _keyPrefix + noteId.toString();

    final lastSaved = _cache[noteId] ?? prefs.getDouble(key) ?? 0.0;
    if ((scrollOffset - lastSaved).abs() < significantChange && scrollOffset > 0) {
      return; // Cambio no significativo, no guardar
    }

    _cache[noteId] = scrollOffset;
    await prefs.setDouble(key, scrollOffset);
  }

  /// Guarda la posición **inmediatamente** (sin filtro de cambio significativo).
  /// Útil para dispose y background.
  static Future<void> saveProgressNow(int noteId, double scrollOffset) async {
    if (noteId <= 0 || scrollOffset < 0) return;

    final prefs = await _instance;
    final key = _keyPrefix + noteId.toString();

    _cache[noteId] = scrollOffset;
    await prefs.setDouble(key, scrollOffset);
  }

  // ── Lectura ──

  /// Obtiene la posición de scroll guardada para una nota.
  /// Retorna 0.0 si no hay progreso previo.
  static Future<double> getProgress(int noteId) async {
    if (noteId <= 0) return 0.0;

    if (_cache.containsKey(noteId)) {
      return _cache[noteId]!;
    }

    final prefs = await _instance;
    final key = _keyPrefix + noteId.toString();
    final value = prefs.getDouble(key) ?? 0.0;
    _cache[noteId] = value;
    return value;
  }

  // ── Borrado ──
  // (No se implementa clearProgress porque modificar el flujo de borrado
  //  de notas rompería la restricción de no tocar StorageService ni los
  //  métodos de borrado existentes. Los entries huérfanos en SharedPreferences
  //  son inofensivos: < 1 KB aunque se acumulen cientos de notas.)
}
