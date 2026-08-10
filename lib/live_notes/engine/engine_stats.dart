/// Estadísticas de ejecución del Live Notes Engine.
///
/// Almacena métricas de cada análisis para propósitos de depuración
/// y monitoreo de rendimiento.
///
/// ## Uso
///
/// ```dart
/// final stats = engine.stats;
/// debugPrint('Ejecutados: ${stats.detectorsExecuted}');
/// debugPrint('Omitidos:  ${stats.detectorsSkipped}');
/// debugPrint('Tiempo:    ${stats.analysisDuration.inMilliseconds}ms');
/// ```
///
/// ## Filosofía
///
/// Las estadísticas son exclusivamente para debug. No se muestran en la UI.
/// En futuras fases podrían integrarse con herramientas de monitoreo.
class EngineStats {
  /// Cantidad de detectores que ejecutaron [detect].
  int detectorsExecuted;

  /// Cantidad de detectores omitidos porque [shouldRun] retornó `false`.
  int detectorsSkipped;

  /// Cantidad total de resultados producidos.
  int totalResults;

  /// Tiempo total del análisis completo.
  Duration analysisDuration;

  /// Crea una instancia con todas las métricas en cero.
  EngineStats({
    this.detectorsExecuted = 0,
    this.detectorsSkipped = 0,
    this.totalResults = 0,
    this.analysisDuration = Duration.zero,
  });

  /// Reinicia todas las métricas a cero.
  ///
  /// Se llama automáticamente al inicio de cada [analyze].
  void reset() {
    detectorsExecuted = 0;
    detectorsSkipped = 0;
    totalResults = 0;
    analysisDuration = Duration.zero;
  }

  /// Retorna un resumen legible de las estadísticas.
  @override
  String toString() {
    return 'EngineStats('
        'executed: $detectorsExecuted, '
        'skipped: $detectorsSkipped, '
        'results: $totalResults, '
        'time: ${analysisDuration.inMilliseconds}ms)';
  }
}
