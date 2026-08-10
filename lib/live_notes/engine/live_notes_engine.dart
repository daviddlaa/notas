import 'detector_registry.dart';
import 'engine_stats.dart';
import 'preprocessor/text_preprocessor.dart';
import '../models/live_note_result.dart';

/// Motor principal de Live Notes.
///
/// Recibe el texto de una nota y ejecuta todos los detectores registrados
/// para producir resultados inteligentes sin modificar el contenido original.
///
/// ## Pipeline de análisis
///
/// ```
/// Texto
///   │
///   ▼
/// Paso 1: Preprocess (TextPreprocessor)
///   │  normaliza espacios, saltos, trim
///   ▼
/// Paso 2: Cache hit?
///   ├── Sí → Retornar resultado cacheado inmediatamente
///   └── No → Continuar
///   │
///   ▼
/// Paso 3: Filtrar detectores con shouldRun()
///   │  O(1) por detector
///   ▼
/// Paso 4: Ejecutar detect() en cada detector filtrado
///   │  Análisis completo solo donde aplica
///   ▼
/// Paso 5: Eliminar resultados null
///   │
///   ▼
/// Paso 6: Ordenar por prioridad
///   │  Menor número = mayor prioridad
///   ▼
/// Paso 7: Cachear resultado
///   │
///   ▼
/// Resultado final
/// ```
///
/// ## Características arquitectónicas
///
/// - **Puramente Dart** — sin dependencia de Flutter.
/// - **Desacoplado** — los detectores se registran externamente vía [DetectorRegistry].
/// - **O(n * d)** — una pasada sobre cada detector que pasa el filtro shouldRun.
/// - **No modifica el texto de la nota** — solo analiza.
/// - **Caché inteligente** — no re-ejecuta detectores si el texto no cambió.
/// - **Estadísticas integradas** — [stats] registra ejecuciones, omisiones y tiempos.
/// - **Preparado para isolates** — detectores costosos (OCR, PDF, IA) pueden
///   ejecutarse en isolates sin modificar el pipeline.
///
/// ## Uso básico
///
/// ```dart
/// final engine = LiveNotesEngine();
/// final results = engine.analyze(text);
/// ```
///
/// ## Extensibilidad
///
/// Para agregar un nuevo tipo de detección:
///
/// 1. Implementar [LiveNoteDetector] (con [shouldRun] y [detect]).
/// 2. Crear una clase concreta que extienda [DetectorResult] para los datos.
/// 3. Crear un widget de UI para mostrar el resultado.
/// 4. Registrar el detector en [DetectorRegistry].
///
/// Sin modificar el engine ni el editor.
class LiveNotesEngine {
  final DetectorRegistry _registry;
  final _AnalysisCache _cache = _AnalysisCache();

  /// Estadísticas del último análisis.
  ///
  /// Útil para debug y monitoreo de rendimiento.
  /// No se muestra en la UI (por ahora).
  final EngineStats stats = EngineStats();

  /// Crea el motor con el registry de detectores.
  ///
  /// Si no se proporciona un registry, usa [DetectorRegistry.defaultDetectors].
  LiveNotesEngine({DetectorRegistry? registry})
      : _registry = registry ?? DetectorRegistry.defaultDetectors;

  /// Analiza el [text] y devuelve una lista de resultados detectados.
  ///
  /// El análisis sigue el pipeline definido en la documentación de la clase.
  /// Si el texto no cambió respecto a la última llamada, retorna el resultado
  /// cacheado inmediatamente sin ejecutar detectores.
  ///
  /// Esta operación es O(n * d) donde n es el tamaño del texto procesado
  /// y d es el número de detectores registrados.
  List<LiveNoteResult> analyze(String text) {
    // ── Paso 1: Preprocesar ──
    final cleanText = TextPreprocessor.preprocess(text);

    // ── Paso 2: Verificar caché ──
    final cached = _cache.get(cleanText);
    if (cached != null) return cached;

    // ── Paso 3: Inicializar estadísticas ──
    stats.reset();
    final stopwatch = Stopwatch()..start();

    // ── Paso 4: Pipeline de detección ──
    final results = _runDetectionPipeline(cleanText);

    // ── Paso 5: Registrar estadísticas ──
    stats.analysisDuration = stopwatch.elapsed;

    // ── Paso 6: Cachear y retornar ──
    _cache.set(cleanText, results);
    return results;
  }

  /// Ejecuta el pipeline completo de detección.
  ///
  /// Separado de [analyze] para mantener cada etapa independiente
  /// y facilitar futuras extensiones:
  ///
  /// - Ejecutar detectores específicos en isolates (OCR, PDF, IA).
  /// - Agregar post-procesamiento global.
  /// - Inyectar dependencias por detector.
  ///
  /// ## Pipeline interno
  ///
  /// ```
  /// Recorrer detectores registrados
  ///   │
  ///   ├── shouldRun()? ──no──→ skipped++, continuar
  ///   │   sí
  ///   ├── executed++
  ///   ├── detect()
  ///   ├── null? ──sí──→ continuar
  ///   │   no
  ///   ├── totalResults++
  ///   └── agregar a resultados
  ///   │
  ///   ▼
  /// Ordenar por prioridad
  /// ```
  List<LiveNoteResult> _runDetectionPipeline(String cleanText) {
    final results = <LiveNoteResult>[];

    for (final detector in _registry.all) {
      // ── shouldRun: filtro rápido ──
      if (!detector.shouldRun(cleanText)) {
        stats.detectorsSkipped++;
        continue;
      }

      stats.detectorsExecuted++;

      // ── detect: análisis completo ──
      // En el futuro, detectores pesados (OCR, PDF, IA) podrían
      // ejecutarse aquí mediante un isolate:
      //
      //   final result = await Isolate.run(() => detector.detect(cleanText));
      //
      final result = detector.detect(cleanText);

      // ── null significa "no se detectó nada" ──
      if (result != null) {
        results.add(result);
        stats.totalResults++;
      }
    }

    // ── Ordenar por prioridad (menor número = mayor prioridad) ──
    results.sort((a, b) => a.priority.compareTo(b.priority));

    return results;
  }

  /// Fuerza la limpieza de la caché interna.
  ///
  /// Útil cuando se cambia la configuración de detectores
  /// o después de pruebas unitarias.
  void clearCache() {
    _cache.clear();
  }
}

/// Caché interna del engine para evitar re-ejecutar detectores
/// cuando el texto no ha cambiado.
///
/// ## Estrategia
///
/// Almacena únicamente el último texto analizado:
/// - `_lastHash`: hash del texto (comparación rápida).
/// - `_lastText`: texto completo (comparación exacta contra colisiones).
/// - `_lastResult`: resultados cacheados.
///
/// ## Límites
///
/// No usa paquetes externos. Solo retiene el último resultado.
/// Suficiente para el caso de uso actual (debounce de 300ms en el editor).
///
/// En futuras fases podría expandirse a:
/// - MRU cache con N entradas.
/// - Cache persistente en memoria para sesiones largas.
class _AnalysisCache {
  String? _lastText;
  int? _lastHash;
  List<LiveNoteResult>? _lastResult;

  /// Retorna el resultado cacheado si el [text] coincide exactamente
  /// con el último texto analizado.
  List<LiveNoteResult>? get(String text) {
    final hash = text.hashCode;
    if (_lastHash == hash && _lastText == text) {
      return _lastResult;
    }
    return null;
  }

  /// Almacena el [text] y su [result] en la caché.
  void set(String text, List<LiveNoteResult> result) {
    _lastText = text;
    _lastHash = text.hashCode;
    _lastResult = result;
  }

  /// Limpia la caché.
  void clear() {
    _lastText = null;
    _lastHash = null;
    _lastResult = null;
  }
}
