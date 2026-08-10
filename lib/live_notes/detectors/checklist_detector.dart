import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/checklist_result.dart';

/// Detector de listas de tareas (checklists).
///
/// ## Modos de detección
///
/// ### 1. Explícito (marcadores)
/// Líneas con marcadores visibles:
/// - `[ ] Hacer compras` / `[x] Estudiar`
/// - `☐ Leche` / `☑ Pan`
/// - `- Pendiente` / `• Pendiente`
///
/// ### 2. Implícito (lenguaje natural) ← NUEVO
/// Líneas sin marcadores que un usuario común escribiría:
/// ```
/// hacer ejercicio
/// comprar la ropa para el baile
/// llevar a mi perro al veterinario
/// ```
///
/// ## Heurísticas de detección implícita
///
/// Una línea se considera "candidata a tarea" si:
/// - Tiene entre 3 y 100 caracteres de longitud.
/// - No termina en puntuación de oración (`.` `!` `?` `;` `:`).
/// - Empieza con un verbo en infinitivo español (-ar, -er, -ir) o
///   es una frase corta sin palabras de conexión al inicio.
///
/// Se requiere un mínimo de **3 líneas candidatas** para activar el modo implícito.
///
/// ## Prioridades
/// - Lista explícita (con marcadores): prioridad 20
/// - Lista implícita (lenguaje natural): prioridad 25
class ChecklistDetector implements LiveNoteDetector {
  const ChecklistDetector();

  /// Verbos en infinitivo español más comunes para tareas.
  /// Set para búsqueda O(1). Cualquier palabra terminada en -ar, -er, -ir
  /// se considera verbo incluso si no está en esta lista.
  static const _commonVerbs = {
    'hacer', 'comprar', 'llevar', 'pagar', 'llamar', 'estudiar',
    'trabajar', 'escribir', 'leer', 'cocinar', 'limpiar', 'ordenar',
    'preparar', 'enviar', 'recibir', 'visitar', 'ayudar', 'buscar',
    'encontrar', 'hablar', 'decir', 'poner', 'sacar', 'tomar',
    'dejar', 'pasar', 'entrar', 'salir', 'volver', 'empezar',
    'terminar', 'continuar', 'cambiar', 'mejorar', 'revisar',
    'confirmar', 'reservar', 'vender', 'pedir',
    'contestar', 'preguntar', 'explicar', 'mostrar',
    'aprender', 'correr', 'caminar', 'nadar', 'dormir',
    'despertar', 'levantar', 'bañar', 'vestir', 'arreglar',
    'reparar', 'construir', 'dibujar', 'pintar', 'cantar',
    'bailar', 'tocar', 'jugar', 'ganar', 'perder', 'viajar',
  };

  /// Palabras de conexión al inicio de línea que indican
  /// que NO es una tarea independiente sino continuación de la anterior.
  static const _connectingWords = {
    'y', 'e', 'o', 'u', 'ni', 'que', 'pero', 'mas', 'sino',
    'aunque', 'porque', 'cuando', 'mientras', 'donde', 'como',
    'además', 'también', 'entonces', 'después', 'luego', 'antes',
    'si', 'no', 'para', 'con', 'sin', 'por', 'en', 'un', 'una',
    'el', 'la', 'los', 'las', 'lo', 'su', 'mis', 'tus', 'sus',
    'este', 'esta', 'ese', 'esa', 'aquel', 'aquella',
  };

  @override
  bool shouldRun(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    // ── Fast path: marcadores explícitos ──
    if (trimmed.contains('[ ]') ||
        trimmed.contains('[x]') ||
        trimmed.contains('[X]') ||
        trimmed.contains('☐') ||
        trimmed.contains('☑') ||
        trimmed.contains('- [') ||
        trimmed.contains('• [')) {
      return true;
    }

    // ── Slow path: detección implícita ──
    // Buscar 3+ líneas que parezcan tareas sin marcador
    final lines = trimmed.split('\n');
    int candidateCount = 0;
    for (final rawLine in lines) {
      if (_isTaskCandidate(rawLine.trim())) {
        candidateCount++;
        if (candidateCount >= 3) return true;
      }
    }
    return false;
  }

  /// Determina si una línea es candidata a ser una tarea implícita.
  bool _isTaskCandidate(String line) {
    if (line.isEmpty) return false;

    final len = line.length;
    // Muy corta o muy larga → no es tarea
    if (len < 3 || len > 100) return false;

    // Termina en puntuación de oración → no es tarea
    if (line.endsWith('.') ||
        line.endsWith('!') ||
        line.endsWith('?') ||
        line.endsWith(';') ||
        line.endsWith(':')) {
      return false;
    }

    // Empieza con palabra de conexión → probable continuación
    final firstWord = line.split(RegExp(r'\s+')).first.toLowerCase();
    if (_connectingWords.contains(firstWord)) return false;

    // Empieza con verbo en infinitivo → fuerte señal de tarea
    if (_isSpanishInfinitive(firstWord)) return true;

    // Para frases sin verbo pero cortas (ej: "la ropa para el baile")
    // solo si tiene más de 2 palabras y no es una oración completa
    final wordCount = line.split(RegExp(r'\s+')).length;
    if (wordCount >= 2 && wordCount <= 8) return true;

    return false;
  }

  /// Verifica si una palabra es un verbo en infinitivo español.
  /// [-ar, -er, -ir] o está en la lista de verbos comunes.
  bool _isSpanishInfinitive(String word) {
    if (word.length < 3) return false;
    final suffix = word.substring(word.length - 2);
    if (suffix == 'ar' || suffix == 'er' || suffix == 'ir') return true;
    return _commonVerbs.contains(word);
  }

  @override
  LiveNoteResult? detect(String text) {
    final lines = text.split('\n');

    // ── Paso 1: Detectar items explícitos ──
    // Rastreamos qué líneas ya son explícitas para no duplicarlas
    // como implícitas después.
    final explicitItems = <ChecklistItem>[];
    final explicitLineIndices = <int>{};
    for (int i = 0; i < lines.length; i++) {
      final item = _parseExplicitLine(lines[i]);
      if (item != null) {
        explicitItems.add(item);
        explicitLineIndices.add(i);
      }
    }

    // ── Paso 2: Detectar items implícitos en líneas restantes ──
    // Si hay explícitos, también escaneamos las líneas que NO son
    // explícitas para capturar items implícitos mezclados.
    final implicitItems = <ChecklistItem>[];
    bool hasExplicit = explicitItems.isNotEmpty;

    for (int i = 0; i < lines.length; i++) {
      if (explicitLineIndices.contains(i)) continue; // ya es explícita
      final line = lines[i].trim();
      if (_isTaskCandidate(line)) {
        implicitItems.add(ChecklistItem(name: line, isChecked: false));
      }
    }

    // ── Paso 3: Combinar y decidir ──
    if (hasExplicit) {
      // Si hay explícitos, incluimos también los implícitos detectados
      final allItems = [...explicitItems, ...implicitItems];
      if (allItems.length >= 3 || implicitItems.isNotEmpty) {
        return _buildResult(allItems, 20);
      }
      // Si solo hay 1-2 explícitos y ningún implícito,
      // devolvemos los explícitos de todas formas
      return _buildResult(explicitItems, 20);
    }

    // Solo implícitos: mínimo 3 items
    if (implicitItems.length >= 3) {
      return _buildResult(implicitItems, 25);
    }

    return null;
  }

  /// Construye el [LiveNoteResult] a partir de los items detectados.
  LiveNoteResult _buildResult(List<ChecklistItem> items, int priority) {
    final completed = items.where((i) => i.isChecked).length;
    final total = items.length;

    final subtitle = total == completed
        ? '✅ Todo completado'
        : total == 0
            ? 'Sin tareas'
            : '⬜ $completed de $total';

    return LiveNoteResult(
      type: LiveNoteType.checklist,
      title: 'Lista de tareas',
      subtitle: subtitle,
      icon: 0xf6f0, // Icons.checklist_rounded
      priority: priority,
      data: ChecklistResult(
        items: items,
        completedCount: completed,
        totalCount: total,
      ),
    );
  }

  /// Parsea una línea con formato explícito (marcadores).
  /// Retorna [ChecklistItem] si reconoce el formato, o null si no.
  ChecklistItem? _parseExplicitLine(String rawLine) {
    final line = rawLine.trim();
    if (line.isEmpty) return null;

    // Formato: "- [x] Tarea" o "[x] Tarea"
    final bracketMatch = RegExp(r'^-?\s*\[\s*(x|X| )\s*\]\s*(.+)$').firstMatch(line)
        ?? RegExp(r'^\[\s*(x|X| )\s*\]\s*(.+)$').firstMatch(line);
    if (bracketMatch != null) {
      final isChecked = bracketMatch.group(1)!.toLowerCase() == 'x';
      final name = bracketMatch.group(2)!.trim();
      if (name.isNotEmpty) {
        return ChecklistItem(name: name, isChecked: isChecked);
      }
    }

    // Formato: "☑ Tarea" o "☐ Tarea"
    final symbolMatch = RegExp(r'^[☑☐]\s*(.+)$').firstMatch(line);
    if (symbolMatch != null) {
      final isChecked = line.startsWith('☑');
      final name = symbolMatch.group(1)!.trim();
      if (name.isNotEmpty) {
        return ChecklistItem(name: name, isChecked: isChecked);
      }
    }

    // Formato: "- Tarea" o "• Tarea" (sin marcador = pendiente)
    final dashMatch = RegExp(r'^[-•]\s+(.+)$').firstMatch(line);
    if (dashMatch != null) {
      final name = dashMatch.group(1)!.trim();
      if (name.isNotEmpty) {
        return ChecklistItem(name: name, isChecked: false);
      }
    }

    return null;
  }
}
