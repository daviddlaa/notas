import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/note.dart';
import '../services/qr_utils.dart';
import '../services/reading_progress_service.dart';
import '../services/storage_service.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/sweet_alert.dart';
import '../live_notes/engine/live_notes_engine.dart';
import '../live_notes/models/live_note_result.dart';
import '../live_notes/models/checklist_result.dart';
import '../live_notes/widgets/live_widgets_area.dart';
import '../live_notes/widgets/interactive_checklist.dart';
import 'note_editor_page.dart';
import 'note_player_page.dart';

class NoteReaderPage extends StatefulWidget {
  final Note note;

  const NoteReaderPage({super.key, required this.note});

  /// Transición Fade + Scale para abrir la nota desde Home
  static Route<T> fadeScaleRoute<T>(Note note) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) =>
          NoteReaderPage(note: note),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1.0).animate(
              CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              ),
            ),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  State<NoteReaderPage> createState() => _NoteReaderPageState();
}

class _NoteReaderPageState extends State<NoteReaderPage>
    with TickerProviderStateMixin {
  late Note _note;
  final ScreenshotController _screenshotController = ScreenshotController();
  double _fontSize = 20.0;
  final ScrollController _scrollController = ScrollController();

  // ── Live Notes ──
  List<LiveNoteResult> _liveNoteResults = [];

  // ── Checkboxes interactivos ──
  /// Lista de índices de línea que son items de checklist,
  /// con su nombre y estado actual.
  List<_ChecklistLineInfo> _checklistLines = [];

  // ── Memoria de lectura ──
  double _lastSavedScroll = 0.0;
  AppLifecycleListener? _lifecycleListener;

  static const List<double> fontSizes = <double>[
    18.0,
    22.0,
    26.0,
  ];
  int _currentFontIndex = 1;

  // ── Animations ──
  late AnimationController _headerAnimCtrl;
  late Animation<Offset> _headerSlide;
  late Animation<double> _headerFade;

  late AnimationController _contentAnimCtrl;
  late Animation<Offset> _contentSlide;
  late Animation<double> _contentFade;

  // ── Debug logger (solo Debug) ──
  static void _logNoteInfo(Note note, int openTimeMs) {
    // debugPrint solo se ejecuta en modo Debug
    final wordCount = note.content.isEmpty
        ? 0
        : note.content.split(RegExp(r'\s+')).length;
    final sizeKB = (note.content.length / 1024).toStringAsFixed(1);
    debugPrint('╔═══════════════════════════════════════════');
    debugPrint('║ NOTE INFO');
    debugPrint('║ Chars:     ${note.content.length}');
    debugPrint('║ Words:     $wordCount');
    debugPrint('║ Size:      $sizeKB KB');
    debugPrint('║ Open time: ${openTimeMs}ms');
    debugPrint('╚═══════════════════════════════════════════');
  }

  @override
  void initState() {
    final stopwatch = Stopwatch()..start();
    super.initState();
    _note = widget.note;
    _fontSize = _calculateInitialFontSize(_note.content);

    // Render time ≈ post-frame callback
    WidgetsBinding.instance.addPostFrameCallback((_) {
      stopwatch.stop();
      _logNoteInfo(_note, stopwatch.elapsedMilliseconds);
    });

    // Header: Fade + Slide from top, 250ms, easeOut
    _headerAnimCtrl = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _headerAnimCtrl,
      curve: Curves.easeOut,
    ));
    _headerFade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
      parent: _headerAnimCtrl,
      curve: Curves.easeOut,
    ));

    // Content: Fade + slight vertical slide, 200ms, easeOut
    _contentAnimCtrl = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _contentSlide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _contentAnimCtrl,
      curve: Curves.easeOut,
    ));
    _contentFade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
      parent: _contentAnimCtrl,
      curve: Curves.easeOut,
    ));

    // Start sequenced: header first, content after 100ms
    _headerAnimCtrl.forward();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _contentAnimCtrl.forward();
    });

    // ── Memoria de lectura: listener de scroll ──
    _scrollController.addListener(_onScrollChanged);

    // ── Memoria de lectura: restaurar progreso guardado ──
    _restoreReadingProgress();

    // ── Live Notes: análisis del contenido de la nota ──
    _runLiveNotesAnalysis();

    // ── Memoria de lectura: guardar al pasar a background ──
    _lifecycleListener = AppLifecycleListener(
      onPause: _saveReadingProgressImmediate,
      onInactive: _saveReadingProgressImmediate,
      onDetach: _saveReadingProgressImmediate,
    );
  }

  @override
  void dispose() {
    // ── Memoria de lectura: guardar inmediatamente al salir ──
    _saveReadingProgressImmediate();

    _scrollController.removeListener(_onScrollChanged);
    _lifecycleListener?.dispose();
    _headerAnimCtrl.dispose();
    _contentAnimCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  double _calculateInitialFontSize(String content) {
    final length = content.length;
    if (length < 200) return 26.0;
    if (length < 500) return 22.0;
    if (length < 1000) return 18.0;
    return 14.0;
  }

  /// Fecha inteligente: "🕒 Hace 2 horas" o "17 jul · 14:35"
  String _formatSmartDate(String dateStr) {
    if (dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 1) return '🕒 Ahora';
      if (diff.inMinutes < 60) return '🕒 Hace ${diff.inMinutes} min';
      if (diff.inHours < 24) return '🕒 Hace ${diff.inHours}h';
      if (diff.inDays == 1) return '🕒 Ayer';
      if (diff.inDays < 7) return '🕒 Hace ${diff.inDays} días';
      // Default formato: "17 jul · 14:35"
      return DateFormat('d MMM · HH:mm').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  // ═══════════════════════════════════════════════
  // MEMORIA DE LECTURA
  // ═══════════════════════════════════════════════

  /// Restaura la posición de scroll guardada para esta nota.
  /// Espera a que el contenido esté renderizado (post-frame) y
  /// ajusta automáticamente si el contenido se acortó.
  /// Usa animateTo con 150ms para una transición sutil.
  Future<void> _restoreReadingProgress() async {
    if (_note.id == null) return;

    final savedOffset = await ReadingProgressService.getProgress(_note.id!);
    if (savedOffset <= 0) return; // Sin progreso previo

    // Esperar a que el layout esté completo antes de restaurar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      final maxScroll = _scrollController.position.maxScrollExtent;
      if (maxScroll <= 0) return; // Contenido sin scroll

      // Clampear al máximo posible (nota pudo acortarse)
      final target = savedOffset.clamp(0.0, maxScroll);

      // Animar sutilmente al progreso guardado
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
      _lastSavedScroll = target;
    });
  }

  /// Guarda el progreso cuando el scroll cambia significativamente.
  void _onScrollChanged() {
    if (!_scrollController.hasClients) return;
    if (_note.id == null) return;

    final currentOffset = _scrollController.offset;

    // Solo guardar si el cambio es significativo
    if ((currentOffset - _lastSavedScroll).abs()
        >= ReadingProgressService.significantChange) {
      _lastSavedScroll = currentOffset;
      ReadingProgressService.saveProgress(_note.id!, currentOffset);
    }
  }

  /// Guarda el progreso inmediatamente (sin filtro de cambio).
  /// Se usa en dispose() y al pasar a background.
  void _saveReadingProgressImmediate() {
    if (_note.id == null) return;
    if (!_scrollController.hasClients) return;

    final currentOffset = _scrollController.offset;
    if (currentOffset > 0) {
      _lastSavedScroll = currentOffset;
      ReadingProgressService.saveProgressNow(_note.id!, currentOffset);
    }
  }

  // ═══════════════════════════════════════════════
  // LIVE NOTES: ANÁLISIS DEL CONTENIDO
  // ═══════════════════════════════════════════════

  /// Escanea el contenido en busca de líneas que sean items de checklist.
  ///
  /// Primero intenta usar los resultados del [LiveNotesEngine] (que detecta
  /// items implícitos como "hacer ejercicio"). Si el engine detectó un
  /// checklist, mapea los nombres de items a las líneas del texto.
  /// Como fallback, usa [parseChecklistLine] que solo reconoce formatos
  /// explícitos ([ ], [x], ☐, -, •).
  void _scanChecklistLines() {
    final lines = _note.content.split('\n');
    final checklistLines = <_ChecklistLineInfo>[];

    // Intentar obtener el ChecklistResult del engine
    ChecklistResult? engineResult;
    for (final result in _liveNoteResults) {
      if (result.type == LiveNoteType.checklist) {
        engineResult = result.data as ChecklistResult?;
        break;
      }
    }

    if (engineResult != null) {
      // Mapear nombres de items detectados por el engine a líneas del texto
      final itemNames = engineResult.items.map((e) => e.name).toSet();
      final itemStates = {
        for (final item in engineResult.items) item.name: item.isChecked
      };

      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;

        // Intentar parseo explícito primero
        final parsed = parseChecklistLine(line);
        if (parsed.$1 != null) {
          checklistLines.add(_ChecklistLineInfo(
            lineIndex: i,
            item: parsed.$1!,
          ));
        } else if (itemNames.contains(trimmed)) {
          // Item implícito detectado por el engine
          checklistLines.add(_ChecklistLineInfo(
            lineIndex: i,
            item: ChecklistItem(
              name: trimmed,
              isChecked: itemStates[trimmed] ?? false,
            ),
          ));
        }
      }
    } else {
      // Fallback: solo formatos explícitos
      for (int i = 0; i < lines.length; i++) {
        final parsed = parseChecklistLine(lines[i]);
        if (parsed.$1 != null) {
          checklistLines.add(_ChecklistLineInfo(
            lineIndex: i,
            item: parsed.$1!,
          ));
        }
      }
    }

    _checklistLines = checklistLines;
  }

  /// Ejecuta el análisis de Live Notes sobre el contenido de la nota.
  /// El setState se difiere a postFrameCallback para evitar llamarlo en initState.
  void _runLiveNotesAnalysis() {
    final text = _note.content;
    final engine = LiveNotesEngine();
    final results = engine.analyze(text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _liveNoteResults = results;
          _scanChecklistLines();
        });
      }
    });
  }

  /// Togglea un item de checklist en el contenido.
  /// Modifica la línea correspondiente en [_note.content] y guarda en StorageService.
  /// Togglea un item de checklist en el contenido.
  ///
  /// Maneja tanto formatos explícitos ([x] nombre) como implícitos
  /// (texto plano sin marcador). Modifica la línea correspondiente
  /// en [_note.content] y guarda en [StorageService].
  Future<void> _toggleChecklistReader(int index) async {
    if (index < 0 || index >= _checklistLines.length) return;
    final info = _checklistLines[index];
    final lines = _note.content.split('\n');
    final rawLine = lines[info.lineIndex];
    final trimmed = rawLine.trim();

    String newLine;
    if (info.item.isChecked) {
      // ✅ → ☐: desmarcar
      final parsed = parseChecklistLine(rawLine);
      if (parsed.$1 != null) {
        // Era explícito [x]: convertir a [ ]
        newLine = _isExplicitBracket(rawLine)
            ? '[ ] ${parsed.$1!.name}'
            : parsed.$1!.name;
      } else {
        // No debería pasar, pero si pasa, dejar igual
        newLine = trimmed;
      }
    } else {
      // ☐ → ✅: marcar
      final parsed = parseChecklistLine(rawLine);
      if (parsed.$1 != null) {
        // Era explícito [ ]: convertir a [x]
        newLine = '[x] ${parsed.$1!.name}';
      } else {
        // Era implícito (texto plano): añadir [x]
        newLine = '[x] $trimmed';
      }
    }

    lines[info.lineIndex] = newLine;
    final newContent = lines.join('\n');

    // Guardar en StorageService
    if (_note.id != null) {
      final updatedNote = _note.copyWith(
        content: newContent,
        updatedAt: DateTime.now().toIso8601String(),
      );
      await StorageService.updateNote(updatedNote);
      setState(() {
        _note = updatedNote;
        _scanChecklistLines();
        // Re-ejecutar Live Notes para mantener consistencia
        _runLiveNotesAnalysis();
      });
    } else {
      setState(() {
        _note = _note.copyWith(content: newContent);
        _scanChecklistLines();
      });
    }

    HapticFeedback.lightImpact();
  }

  /// Verifica si una línea usa formato explícito de corchetes.
  bool _isExplicitBracket(String line) {
    final trimmed = line.trim();
    return trimmed.startsWith('[') || trimmed.startsWith('- [') || trimmed.startsWith('• [');
  }

  /// Construye el área de Live Widgets (tarjetas inteligentes).
  /// Retorna [SizedBox.shrink] si no hay resultados.
  Widget _buildLiveWidgetsArea(ColorScheme colorScheme) {
    if (_liveNoteResults.isEmpty) return const SizedBox.shrink();
    return LiveWidgetsArea(
      results: _liveNoteResults,
      colorScheme: colorScheme,
    );
  }

  // ═══════════════════════════════════════════════

  Future<void> _shareAsImage() async {
    // Validar tamaño antes de intentar screenshot
    if (_note.content.length > 50000) {
      final shareText = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Nota demasiado grande'),
          content: const Text(
            'La nota es demasiado grande para convertirla en imagen. '
            '¿Deseas compartir únicamente el texto?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Compartir texto'),
            ),
          ],
        ),
      );

      if (shareText == true) {
        // Compartir solo el texto
        await Share.share(
          '${_note.title}\n\n${_note.content}',
          subject: _note.title,
        );
      }
      return;
    }

    try {
      final Uint8List? imageBytes = await _screenshotController.capture(
        pixelRatio: _computeSafePixelRatio(),
        delay: const Duration(milliseconds: 100),
      );

      if (imageBytes == null) {
        if (mounted) {
          SweetAlert.show(
            context: context,
            type: AlertType.error,
            message: 'Error al crear imagen',
          );
        }
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final safeTitle = _note.title
          .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final fileName =
          'nota_${safeTitle.isEmpty ? 'sin_titulo' : safeTitle}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      await Share.shareXFiles([XFile(file.path)], text: _note.title);
    } catch (e) {
      if (mounted) {
        SweetAlert.show(
          context: context,
          type: AlertType.error,
          message: 'Error: $e',
        );
      }
    }
  }

  /// Calcula un pixelRatio seguro para la captura.
  ///
  /// A pixelRatio fijo de 3.0, las notas muy largas producen una imagen cuya
  /// altura supera el tamaño máximo de textura de Android (~4096-8192px),
  /// lo que se traduce en una captura negra o vacía. Aquí se reduce el ratio
  /// de forma proporcional para que la imagen siempre quepa en límites seguros.
  double _computeSafePixelRatio() {
    const double baseRatio = 3.0;
    const double maxOutputDim = 4096.0;

    final double screenWidth = MediaQuery.of(context).size.width;
    final double contentWidth = (screenWidth - 72.0).clamp(100.0, 2000.0);
    final double avgCharWidth = _fontSize * 0.5;
    final int charsPerLine =
        (contentWidth / avgCharWidth).floor().clamp(1, 1000);

    int renderedLines = 0;
    for (final line in _note.content.split('\n')) {
      renderedLines += line.isEmpty ? 1 : (line.length / charsPerLine).ceil();
    }
    final double estLogicalHeight = renderedLines * _fontSize * 1.9;

    return (maxOutputDim / estLogicalHeight).clamp(1.0, baseRatio).toDouble();
  }

  /// Copia al portapapeles con indicador de progreso para textos grandes.
  void copyText(String text) {
    if (text.length > 100000) {
      // Mostrar indicador de progreso breve para evitar sensación de congelamiento
      SweetAlert.show(
        context: context,
        type: AlertType.info,
        message: 'Copiando nota muy grande...',
        duration: const Duration(milliseconds: 800),
      );
      // Usar un micro delay para que la UI respire antes de copiar
      Future.delayed(const Duration(milliseconds: 50), () {
        Clipboard.setData(ClipboardData(text: text));
      });
    } else {
      Clipboard.setData(ClipboardData(text: text));
      SweetAlert.show(
        context: context,
        type: AlertType.info,
        message: 'Texto copiado al portapapeles',
      );
    }
  }

  Future<void> _deleteNote() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Apunte'),
        content: const Text('¿Seguro que quieres eliminar este apunte?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && _note.id != null) {
      await StorageService.deleteNote(_note.id!);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    }
  }

  /// Muestra un BottomSheet moderno con información detallada de la nota.
  void _showNoteInfo() {
    final colorScheme = Theme.of(context).colorScheme;
    final charCount = _note.content.length;
    final wordCount = _note.content.isEmpty
        ? 0
        : _note.content.split(RegExp(r'\s+')).length;
    final lineCount = _note.content.isEmpty
        ? 0
        : _note.content.split('\n').length;
    final sizeKB = (_note.content.length * 1.0 / 1024).toStringAsFixed(1);
    final readTimeMinutes = (wordCount / 200).ceil();
    final readTimeStr = readTimeMinutes < 1
        ? '<1 minuto'
        : readTimeMinutes == 1
            ? '1 minuto'
            : '$readTimeMinutes minutos';

    String statusText;
    Color statusColor;
    switch (_note.syncStatus) {
      case 'synced':
        statusText = 'Sincronizada';
        statusColor = Colors.green;
        break;
      case 'pending':
        statusText = 'Pendiente';
        statusColor = Colors.orange;
        break;
      default:
        statusText = 'Local';
        statusColor = Colors.grey;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Title
              Text(
                'Información de la nota',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              // Título
              _infoRow(colorScheme, 'Título', _note.title),
              const Divider(height: 20),
              _infoRow(colorScheme, 'Creada', _formatSmartDate(_note.createdAt)),
              if (_note.updatedAt != null) ...[
                const Divider(height: 20),
                _infoRow(colorScheme, 'Editada', _formatSmartDate(_note.updatedAt!)),
              ],
              const Divider(height: 20),
              _infoRow(colorScheme, 'Caracteres', _formatNumber(charCount)),
              const Divider(height: 20),
              _infoRow(colorScheme, 'Palabras', _formatNumber(wordCount)),
              const Divider(height: 20),
              _infoRow(colorScheme, 'Líneas', _formatNumber(lineCount)),
              const Divider(height: 20),
              _infoRow(colorScheme, 'Tamaño aprox.', '$sizeKB KB'),
              const Divider(height: 20),
              _infoRow(colorScheme, 'Lectura estimada', readTimeStr),
              const Divider(height: 20),
              // Estado
              Row(
                children: [
                  Text(
                    'Estado',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(ColorScheme colorScheme, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  String _formatNumber(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }

  void _cycleFontSize() {
    setState(() {
      _currentFontIndex = (_currentFontIndex + 1) % fontSizes.length;
      _fontSize = fontSizes[_currentFontIndex];
    });
  }

  // ===== MANEJADOR DEL NAVIGATION BAR =====
  void _onReaderNavItemSelected(int index) {
    switch (index) {
      case 0: // QR
        final qrData = QrUtils.encodeNote(_note);
        if (qrData.length > QrUtils.maxEncodedLength) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('QR no disponible — La nota supera el límite para generar un código QR.'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        } else {
          _showQrSheet();
        }
        break;
      case 1: // Copiar
        copyText(_note.content);
        break;
      case 2: // Compartir
        _shareAsImage();
        break;
      case 3: // Editar
        _editNote();
        break;
    }
  }

  Future<void> _editNote() async {
    final result = await Navigator.push<Note>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(note: _note),
      ),
    );
    if (result != null && result.id != null) {
      final allNotes = await StorageService.getNotes();
      final refreshedNote = allNotes.firstWhere(
        (n) => n.id == result.id,
        orElse: () => result,
      );
      setState(() {
        _note = refreshedNote;
      });
      // Re-ejecutar Live Notes con el contenido actualizado
      _runLiveNotesAnalysis();
    } else if (result != null) {
      setState(() {
        _note = result;
      });
      // Re-ejecutar Live Notes con el contenido actualizado
      _runLiveNotesAnalysis();
    }
  }

  void _showQrSheet() {
    final colorScheme = Theme.of(context).colorScheme;

    String? userId;
    try {
      userId = FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      userId = null;
    }

    final qrData = QrUtils.encodeNote(_note, userId: userId);
    final isTooLong = qrData.length > QrUtils.maxEncodedLength;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Icon(
                  CupertinoIcons.qrcode_viewfinder,
                  size: 32,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  'Compartir nota vía QR',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Escanea este código con otro dispositivo',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),

                if (isTooLong)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          CupertinoIcons.exclamationmark_triangle,
                          size: 48,
                          color: colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Nota demasiado larga para QR',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Usa la opción Compartir como imagen en su lugar',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(24),
                    margin: const EdgeInsets.symmetric(horizontal: 32),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _note.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: QrImageView(
                            data: qrData,
                            version: QrVersions.auto,
                            size: 200,
                            eyeStyle: QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: colorScheme.onSurface,
                            ),
                            dataModuleStyle: QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: colorScheme.onSurface,
                            ),
                            backgroundColor: colorScheme.surface,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${_note.content.length} caracteres',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 20),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cerrar'),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(ColorScheme colorScheme, bool isTextTooLong) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 0),
      child: Row(
        children: [
          // Back — área táctil 48×48 (MD3) con ripple circular
          Tooltip(
            message: 'Volver',
            child: SizedBox(
              width: 48,
              height: 48,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      CupertinoIcons.back,
                      size: 20,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 2), // 2px separación (estilo Google Keep)
          // Title
          Expanded(
            child: Text(
              _note.title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Play (TTS)
          Tooltip(
            message: isTextTooLong
                ? 'Lectura por voz no disponible\nNotas mayores a 500 caracteres no pueden reproducirse.'
                : 'Reproducir texto',
            child: IconButton(
              constraints: const BoxConstraints.tightFor(
                width: 40,
                height: 40,
              ),
              splashRadius: 20,
              icon: Icon(
                CupertinoIcons.play_circle,
                color: isTextTooLong
                    ? colorScheme.onSurfaceVariant.withValues(alpha: 0.35)
                    : colorScheme.onSurface,
              ),
              onPressed: isTextTooLong
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NotePlayerPage(note: _note),
                        ),
                      );
                    },
            ),
          ),
          // Font size (Aa)
          Tooltip(
            message: 'Cambiar tamaño de letra',
            child: IconButton(
              constraints: const BoxConstraints.tightFor(
                width: 40,
                height: 40,
              ),
              splashRadius: 20,
              icon: Icon(
                CupertinoIcons.textformat_size,
                color: colorScheme.onSurface,
              ),
              onPressed: _cycleFontSize,
            ),
          ),
          // Menu (⋮)
          Tooltip(
            message: 'Más opciones',
            child: PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert,
                color: colorScheme.onSurface,
              ),
              onSelected: (value) {
                switch (value) {
                  case 'delete':
                    _deleteNote();
                    break;
                  case 'info':
                    _showNoteInfo();
                    break;
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'info',
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 20),
                      SizedBox(width: 8),
                      Text('Información de la nota'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline,
                          color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Eliminar nota',
                          style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Línea de acento muy tenue que conecta visualmente con el color
  /// de la tarjeta en Home (continuidad cromática).
  Widget _buildColorAccent(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(left: 52, right: 20),
      child: Container(
        height: 1.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colorScheme.primary.withValues(alpha: 0.07),
              Colors.transparent,
            ],
            stops: const [0.0, 0.3],
          ),
        ),
      ),
    );
  }

  Widget _buildDateRow(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(52, 4, 20, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _formatSmartDate(_note.createdAt),
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 0.2,
            fontWeight: FontWeight.w400,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }

  /// Separador con gradiente que desaparece hacia los extremos.
  Widget _buildGradientDivider(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(52, 8, 20, 0),
      child: Container(
        height: 0.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              colorScheme.outlineVariant.withValues(alpha: 0.35),
              Colors.transparent,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  /// Items para el Navigation Bar del lector.
  static const List<NavBarItem> _readerNavItems = [
    NavBarItem(icon: CupertinoIcons.qrcode_viewfinder, label: 'QR'),
    NavBarItem(icon: CupertinoIcons.doc_on_doc, label: 'Copiar'),
    NavBarItem(icon: CupertinoIcons.share, label: 'Compartir'),
    NavBarItem(
      icon: CupertinoIcons.pencil,
      label: 'Editar',
      isProminent: true,
    ),
  ];

  /// Contenido con estado vacío preparado.
  /// Renderiza líneas de checklist con checkboxes interactivos
  /// y el resto como texto seleccionable.
  Widget _buildContent(ColorScheme colorScheme) {
    if (_note.content.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 52),
          child: Text(
            'Sin contenido',
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    // Si hay líneas de checklist, renderizar con checkboxes
    if (_checklistLines.isNotEmpty) {
      return _buildContentWithCheckboxes(colorScheme);
    }

    // El ColoredBox con el color de superficie garantiza que la imagen
    // capturada tenga un fondo opaco. Sin él, el PNG sale con fondo
    // transparente y las apps de chat lo muestran en negro (texto invisible).
    return Screenshot(
      controller: _screenshotController,
      child: ColoredBox(
        color: colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SelectableText(
            _note.content,
            style: TextStyle(
              fontSize: _fontSize,
              height: 1.9,
              letterSpacing: 0.15,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  /// Renderiza el contenido línea por línea, mostrando checkboxes
  /// en las líneas detectadas como items de checklist.
  Widget _buildContentWithCheckboxes(ColorScheme colorScheme) {
    final lines = _note.content.split('\n');
    final children = <Widget>[];
    int checklistIdx = 0;

    for (int lineIdx = 0; lineIdx < lines.length; lineIdx++) {
      // Verificar si esta línea es un item de checklist conocido
      if (checklistIdx < _checklistLines.length &&
          _checklistLines[checklistIdx].lineIndex == lineIdx) {
        final info = _checklistLines[checklistIdx];
        children.add(
          _buildCheckboxRow(info, checklistIdx, colorScheme),
        );
        checklistIdx++;
      } else {
        // Línea normal: texto seleccionable
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: SelectableText(
              lines[lineIdx],
              style: TextStyle(
                fontSize: _fontSize,
                height: 1.9,
                letterSpacing: 0.15,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        );
      }
    }

    // ColoredBox opaco: mismo motivo que en _buildContent, evita el fondo
    // transparente que las apps de chat renderizan en negro.
    return Screenshot(
      controller: _screenshotController,
      child: ColoredBox(
        color: colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ),
    );
  }

  /// Fila de checkbox + texto para un item de checklist.
  Widget _buildCheckboxRow(
    _ChecklistLineInfo info,
    int index,
    ColorScheme colorScheme,
  ) {
    final isChecked = info.item.isChecked;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Checkbox táctil
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SizedBox(
              width: 24,
              height: 24,
              child: Transform.scale(
                scale: 0.8,
                child: Checkbox(
                  value: isChecked,
                  onChanged: (_) => _toggleChecklistReader(index),
                  activeColor: colorScheme.primary,
                  checkColor: colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(3),
                  ),
                  side: BorderSide(
                    color: isChecked
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Texto del item
          Expanded(
            child: GestureDetector(
              onTap: () => _toggleChecklistReader(index),
              child: SelectableText(
                info.item.name,
                style: TextStyle(
                  fontSize: _fontSize,
                  height: 1.9,
                  letterSpacing: 0.15,
                  decoration: isChecked
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  decorationColor:
                      colorScheme.onSurface.withValues(alpha: 0.4),
                  color: isChecked
                      ? colorScheme.onSurface.withValues(alpha: 0.45)
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isTextTooLong = _note.content.length > 500;
    final isNoteLarge = _note.content.length > 100000;

    // Scroll physics: Bouncing en iOS, Clamping en Android
    final scrollPhysics = Platform.isIOS
        ? const BouncingScrollPhysics()
        : const ClampingScrollPhysics();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        bottomNavigationBar: HomeNavigationBar(
          currentIndex: -1, // -1 = ningún item activo
          items: _readerNavItems,
          onItemSelected: _onReaderNavItemSelected,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // ── 1. Header animado ──
              FadeTransition(
                opacity: _headerFade,
                child: SlideTransition(
                  position: _headerSlide,
                  child: _buildHeaderRow(colorScheme, isTextTooLong),
                ),
              ),

              // ── 2. Acento cromático (continuidad con Home) ──
              FadeTransition(
                opacity: _headerFade,
                child: _buildColorAccent(colorScheme),
              ),

              // ── 3. Fecha elegante ──
              FadeTransition(
                opacity: _headerFade,
                child: _buildDateRow(colorScheme),
              ),

              // ── 4. Separador con gradiente ──
              FadeTransition(
                opacity: _contentFade,
                child: _buildGradientDivider(colorScheme),
              ),

              // ── 5. LIVE WIDGETS: tarjetas inteligentes entre header y contenido ──
              _buildLiveWidgetsArea(colorScheme),

              // ── 6. Contenido scrollable + animado ──
              Expanded(
                child: FadeTransition(
                  opacity: _contentFade,
                  child: SlideTransition(
                    position: _contentSlide,
                    child: Scrollbar(
                      thumbVisibility: false,
                      interactive: !isNoteLarge, // No interactivo para notas >100K chars
                      radius: const Radius.circular(20),
                      controller: _scrollController,
                      child: SingleChildScrollView(
                        controller: _scrollController,
                        physics: scrollPhysics,
                        padding: const EdgeInsets.fromLTRB(52, 0, 20, 20),
                        child: _buildContent(colorScheme),
                      ),
                    ),
                  ),
                ),
              ),

              // ── 6. Footer eliminado → se usa bottomNavigationBar ──
            ],
          ),
        ),
      ),
    );
  }
}

/// Información de una línea detectada como item de checklist en el Reader.
class _ChecklistLineInfo {
  /// Índice de la línea en el contenido.
  final int lineIndex;

  /// Item de checklist parseado.
  final ChecklistItem item;

  const _ChecklistLineInfo({
    required this.lineIndex,
    required this.item,
  });
}
