// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/note.dart';
import '../services/reading_progress_service.dart';
import '../services/storage_service.dart';
import '../services/qr_utils.dart';
import '../widgets/formatting_toolbar.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/sweet_alert.dart';
import '../live_notes/engine/live_notes_engine.dart';
import '../live_notes/models/live_note_result.dart';
import '../live_notes/models/calculator_result.dart';
import '../live_notes/models/checklist_result.dart';
import '../live_notes/models/reminder_result.dart';
import '../live_notes/models/url_result.dart';
import '../live_notes/models/phone_result.dart';
import '../live_notes/models/email_result.dart';
import '../live_notes/models/numbered_list_result.dart';
import '../live_notes/widgets/live_widgets_area.dart';
import 'note_reader_page.dart';

/// Estados visuales del indicador de auto-guardado.
enum _SaveIndicatorState {
  /// Sin indicador visible
  none,
  /// Puntito naranja: hay cambios sin guardar
  unsaved,
  /// Checkmark verde: guardado completado
  saved,
}

class NoteEditorPage extends StatefulWidget {
  final Note? note;
  final String? initialContent;

  const NoteEditorPage({super.key, this.note, this.initialContent});

  /// Transición Fade + Scale (idéntica a Reader para continuidad visual)
  static Route<T> fadeScaleRoute<T>(Note? note, {String? initialContent}) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) =>
          NoteEditorPage(note: note, initialContent: initialContent),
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
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage>
    with TickerProviderStateMixin {
  final titleController = TextEditingController();
  final contentController = TextEditingController();
  final FocusNode _contentFocusNode = FocusNode();
  final List<String> _history = [];
  static const int _maxHistory = 5;
  final ScrollController _scrollController = ScrollController();

  // ── Auto-save timer ──
  Timer? _autoSaveTimer;
  bool _hasUnsavedChanges = false;

  // ── Indicador de estado del auto-save ──
  _SaveIndicatorState _saveIndicatorState = _SaveIndicatorState.none;
  Timer? _saveIndicatorTimer;

  // ── Indicador de tamaño ──
  final ValueNotifier<int> _charCountNotifier = ValueNotifier<int>(0);
  bool _extremeWarningShown = false;

  // ── Live Notes ──
  final LiveNotesEngine _liveNotesEngine = LiveNotesEngine();
  Timer? _liveNotesDebounce;
  List<LiveNoteResult> _liveNoteResults = [];
  bool _liveWidgetsVisible = true;

  // ── Memoria de lectura ──
  double _lastSavedScroll = 0.0;
  AppLifecycleListener? _lifecycleListener;

  // ── Animations ──
  late AnimationController _headerAnimCtrl;
  late Animation<Offset> _headerSlide;
  late Animation<double> _headerFade;

  late AnimationController _contentAnimCtrl;
  late Animation<Offset> _contentSlide;
  late Animation<double> _contentFade;

  bool get isEditing => widget.note != null && widget.note!.id != null;

  @override
  void initState() {
    super.initState();
    _initControllers();

    // ── Animations (idénticas a Reader) ──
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

    // ── Auto-save timer cada 3s ──
    _autoSaveTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_hasUnsavedChanges) _performAutoSave();
    });

    // ── Memoria de lectura: listener de scroll ──
    _scrollController.addListener(_onScrollChanged);

    // ── Memoria de lectura: restaurar progreso (solo notas existentes) ──
    if (isEditing) {
      _restoreReadingProgress();
    }

    // ── Debug logger para notas existentes ──
    if (isEditing) {
      final sw = Stopwatch()..start();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        sw.stop();
        _logNoteInfo(widget.note!, sw.elapsedMilliseconds);
      });
    }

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

    _autoSaveTimer?.cancel();
    _saveIndicatorTimer?.cancel();
    _liveNotesDebounce?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _lifecycleListener?.dispose();
    contentController.removeListener(_onContentChanged);
    contentController.removeListener(_markUnsaved);
    titleController.removeListener(_markUnsaved);
    _headerAnimCtrl.dispose();
    _contentAnimCtrl.dispose();
    _scrollController.dispose();
    _charCountNotifier.dispose();
    _contentFocusNode.dispose();
    titleController.dispose();
    contentController.dispose();
    super.dispose();
  }

  Future<void> _initControllers() async {
    // Setup síncrono: controllers antes de cualquier async
    if (widget.note != null) {
      titleController.text = widget.note!.title;
      contentController.text = widget.note!.content;
    } else if (widget.initialContent != null &&
        widget.initialContent!.isNotEmpty) {
      contentController.text = widget.initialContent!;
    }

    // Listeners agregados síncronamente (antes de async)
    titleController.addListener(_markUnsaved);
    contentController.addListener(_markUnsaved);
    contentController.addListener(_onContentChanged);

    // Focus + Live Notes: TODO retrasado 300ms hasta después de que la
    // transición de ruta (220ms Fade+Scale) haya terminado. Si pedimos
    // foco durante la transición, el teclado pelea con la animación y se cierra.
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (widget.note == null) {
          final nextNum = await StorageService.getNextNoteNumber();
          if (mounted) {
            titleController.text = 'NOTA${nextNum.toString().padLeft(3, '0')}';
          }
        }
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _contentFocusNode.requestFocus();
            contentController.selection = TextSelection.fromPosition(
              TextPosition(offset: contentController.text.length),
            );
            _scheduleLiveNotesAnalysis();
          }
        });
      });
    }
  }

  void _onContentChanged() {
    final len = contentController.text.length;
    // SIN setState — _charCountNotifier actualiza solo el SizeIndicator
    _charCountNotifier.value = len;

    // Advertencia única para >200K chars persistida en SharedPreferences
    if (len > 200000 && isEditing && widget.note?.id != null) {
      _checkAndShowExtremeWarning(widget.note!.id!);
    }

    // Live Notes: agendar análisis con debounce de 300ms
    _scheduleLiveNotesAnalysis();
  }

  // ═══════════════════════════════════════════════
  // LIVE NOTES: ANÁLISIS CON DEBOUNCE
  // ═══════════════════════════════════════════════

  /// Programa el análisis de Live Notes con debounce de 300ms.
  /// Si el usuario sigue escribiendo, se cancela el análisis anterior.
  void _scheduleLiveNotesAnalysis() {
    _liveNotesDebounce?.cancel();
    _liveNotesDebounce = Timer(const Duration(milliseconds: 300), () {
      _runLiveNotesAnalysis();
    });
  }

  /// Ejecuta el análisis de Live Notes en el texto actual.
  /// Usa [_liveNotesEngine] (una sola instancia) para aprovechar la caché interna.
  void _runLiveNotesAnalysis() {
    final text = contentController.text;
    final results = _liveNotesEngine.analyze(text);
    
    // Comparar contenido, no referencia (ambos son listas nuevas)
    if (!_listsEqual(results, _liveNoteResults)) {
      setState(() {
        _liveNoteResults = results;
      });
    }
  }

  /// Compara dos listas de LiveNoteResult por su contenido.
  bool _listsEqual(List<LiveNoteResult> a, List<LiveNoteResult> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<void> _checkAndShowExtremeWarning(int noteId) async {
    if (_extremeWarningShown) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'extreme_warning_${noteId}_shown';
    if (prefs.getBool(key) == true) return; // Ya mostrado antes
    _extremeWarningShown = true;
    await prefs.setBool(key, true);
    if (mounted) _showExtremeNoteDialog();
  }

  Future<void> _showExtremeNoteDialog() async {
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Theme.of(ctx).colorScheme.error),
            const SizedBox(width: 8),
            const Expanded(child: Text('Nota extremadamente grande')),
          ],
        ),
        content: const Text(
          'Podrás seguir escribiendo normalmente, pero funciones como compartir, '
          'capturar imagen, leer en voz alta o sincronizar podrían tardar más.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  void _markUnsaved() {
    if (!_hasUnsavedChanges) {
      setState(() {
        _hasUnsavedChanges = true;
        _saveIndicatorState = _SaveIndicatorState.unsaved;
      });
    }
  }

  /// Construye una [Note] con el contenido actual de los controladores.
  /// Útil para retornar al Reader incluso cuando no hay cambios nuevos que guardar.
  /// Retorna `null` si no es una nota existente o el contenido está vacío.
  /// Solo actualiza [updatedAt] si hubo cambios ([_hasUnsavedChanges] es true).
  Note? _buildCurrentNote() {
    if (!isEditing) return null;
    final title = titleController.text.trim();
    final content = contentController.text.trim();
    if (content.isEmpty) return null;
    return widget.note!.copyWith(
      title: title.isEmpty ? widget.note!.title : title,
      content: content,
      updatedAt: _hasUnsavedChanges
          ? DateTime.now().toIso8601String()
          : widget.note!.updatedAt,
      contentHash: QrUtils.computeHash(content),
    );
  }

  /// Realiza el auto-guardado de la nota en edición.
  /// Retorna la [Note] guardada si la operación fue exitosa, o `null` si:
  /// - El contenido está vacío
  /// - No hay cambios sin guardar
  /// - Es una nota nueva (solo se auto-guardan notas existentes)
  /// - Ocurrió un error durante el guardado
  Future<Note?> _performAutoSave() async {
    final title = titleController.text.trim();
    final content = contentController.text.trim();

    if (content.isEmpty) return null; // No guardar vacío

    debugPrint('📝 [AUTO-SAVE] Iniciando auto-guardado...');
    debugPrint('   ├─ isEditing: $isEditing');
    debugPrint('   ├─ title: "${title.length > 30 ? '${title.substring(0, 30)}...' : title}"');
    debugPrint('   └─ content: ${content.length} chars');

    try {
      final now = DateTime.now().toIso8601String();

      if (isEditing) {
        final savedNote = widget.note!.copyWith(
          title: title.isEmpty ? widget.note!.title : title,
          content: content,
          updatedAt: now,
          contentHash: QrUtils.computeHash(content),
        );
        debugPrint('   📥 Llamando a StorageService.updateNote(id=${savedNote.id})...');
        final result = await StorageService.updateNote(savedNote);
        debugPrint('   ✅ StorageService.updateNote result: $result filas afectadas');

        if (mounted) {
          setState(() {
            _hasUnsavedChanges = false;
            _saveIndicatorState = _SaveIndicatorState.saved;
          });
          debugPrint('   ✅ Mostrando checkmark de guardado');
          // Auto-ocultar el checkmark tras 1.5s
          _saveIndicatorTimer?.cancel();
          _saveIndicatorTimer = Timer(const Duration(milliseconds: 1500), () {
            if (mounted) {
              setState(() {
                // Solo ocultar si nadie ha escrito mientras tanto
                if (_saveIndicatorState == _SaveIndicatorState.saved) {
                  _saveIndicatorState = _SaveIndicatorState.none;
                }
              });
            }
          });
        }
        return savedNote;
      }
      // Para notas nuevas, se guardan al salir o explícitamente
      debugPrint('   ⏭️ Nota nueva, saltando auto-guardado');
      return null;
    } catch (e) {
      debugPrint('   ❌ Error en auto-guardado: $e');
      return null;
    }
  }

  Future<void> saveNote() async {
    final title = titleController.text.trim();
    final content = contentController.text.trim();

    if (content.isEmpty) {
      SweetAlert.show(
        context: context,
        type: AlertType.warning,
        message: 'El contenido es requerido',
      );
      return;
    }

    final now = DateTime.now().toIso8601String();
    Note savedNote;

    if (isEditing) {
      savedNote = widget.note!.copyWith(
        title: title.isEmpty ? widget.note!.title : title,
        content: content,
        updatedAt: now,
        contentHash: QrUtils.computeHash(content),
      );
      await StorageService.updateNote(savedNote);
    } else {
      final newNote = Note(
        title: title.isEmpty ? 'SIN TÍTULO' : title,
        content: content,
        createdAt: now,
        contentHash: QrUtils.computeHash(content),
      );
      savedNote = await StorageService.addNote(newNote);
    }

    _autoSaveTimer?.cancel(); // Detener auto-guardado

    if (mounted) {
      if (isEditing) {
        Navigator.pop(context, savedNote);
      } else {
        Navigator.pushReplacement(
          context,
          NoteReaderPage.fadeScaleRoute(savedNote),
        );
      }
    }
  }

  void _addToHistory() {
    _history.add(contentController.text);
    while (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      _addToHistory();
      if (contentController.text.isNotEmpty) {
        contentController.text = '${contentController.text}\n${data.text}';
      } else {
        contentController.text = data.text!;
      }
      // Mover cursor al final
      contentController.selection = TextSelection.fromPosition(
        TextPosition(offset: contentController.text.length),
      );
      if (mounted) setState(() {});
    }
  }

  void _undoPaste() {
    if (_history.isNotEmpty) {
      contentController.text = _history.removeLast();
      setState(() {});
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

    if (confirm == true && (widget.note?.id != null || isEditing)) {
      _autoSaveTimer?.cancel();
      await StorageService.deleteNote(widget.note!.id!);
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    }
  }

  void copyText(String text) {
    Clipboard.setData(ClipboardData(text: text));
    SweetAlert.show(
      context: context,
      type: AlertType.info,
      message: 'Texto copiado al portapapeles',
    );
  }

  // ═══════════════════════════════════════════════
  // MEMORIA DE LECTURA
  // ═══════════════════════════════════════════════

  /// Restaura la posición de scroll guardada para esta nota.
  /// Solo se ejecuta para notas existentes (no para notas nuevas).
  /// Espera a que el contenido esté renderizado (post-frame) y
  /// ajusta automáticamente si el contenido se acortó.
  Future<void> _restoreReadingProgress() async {
    final noteId = widget.note?.id;
    if (noteId == null) return;

    final savedOffset = await ReadingProgressService.getProgress(noteId);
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
    final noteId = widget.note?.id;
    if (!_scrollController.hasClients || noteId == null) return;

    final currentOffset = _scrollController.offset;

    // Solo guardar si el cambio es significativo
    if ((currentOffset - _lastSavedScroll).abs()
        >= ReadingProgressService.significantChange) {
      _lastSavedScroll = currentOffset;
      ReadingProgressService.saveProgress(noteId, currentOffset);
    }
  }

  /// Guarda el progreso inmediatamente (sin filtro de cambio).
  /// Se usa en dispose() y al pasar a background.
  void _saveReadingProgressImmediate() {
    final noteId = widget.note?.id;
    if (!_scrollController.hasClients || noteId == null) return;

    final currentOffset = _scrollController.offset;
    if (currentOffset > 0) {
      _lastSavedScroll = currentOffset;
      ReadingProgressService.saveProgressNow(noteId, currentOffset);
    }
  }

  // ── Debug logger (solo Debug) ──
  static void _logNoteInfo(Note note, int openTimeMs) {
    final wordCount = note.content.isEmpty
        ? 0
        : note.content.split(RegExp(r'\s+')).length;
    final sizeKB = (note.content.length / 1024).toStringAsFixed(1);
    debugPrint('╔═══════════════════════════════════════════');
    debugPrint('║ NOTE INFO (editor)');
    debugPrint('║ Chars:     ${note.content.length}');
    debugPrint('║ Words:     $wordCount');
    debugPrint('║ Size:      $sizeKB KB');
    debugPrint('║ Open time: ${openTimeMs}ms');
    debugPrint('╚═══════════════════════════════════════════');
  }

  // ═══════════════════════════════════════════════

  // ── Items para el Navigation Bar ──
  static const List<NavBarItem> _editorNavItems = [
    NavBarItem(icon: CupertinoIcons.doc_on_clipboard, label: 'Pegar'),
    NavBarItem(icon: CupertinoIcons.arrow_uturn_left, label: 'Deshacer'),
    NavBarItem(
      icon: CupertinoIcons.checkmark_circle,
      label: 'Guardar',
      isProminent: true,
    ),
  ];

  void _onEditorNavItemSelected(int index) {
    switch (index) {
      case 0: // Pegar
        _pasteFromClipboard();
        break;
      case 1: // Deshacer
        _undoPaste();
        break;
      case 2: // Guardar
        saveNote();
        break;
    }
  }

  // ── Header (idéntico a Reader) ──
  Widget _buildHeaderRow(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 0),
      child: Row(
        children: [
          // Back — área táctil 48×48 con ripple circular
          Tooltip(
            message: 'Volver',
            child: SizedBox(
              width: 48,
              height: 48,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () async {
                  debugPrint('📝 [BACK] _hasUnsavedChanges=$_hasUnsavedChanges, isEditing=$isEditing');
                  // Si hay cambios sin guardar, auto-guardar
                  if (_hasUnsavedChanges) {
                    await _performAutoSave();
                  }
                  // Si es nota nueva con contenido, guardar primero
                  if (!isEditing && contentController.text.trim().isNotEmpty) {
                    await saveNote();
                    return;
                  }
                  // SIEMPRE retornar la nota actual al Reader, incluso si no hubo cambios nuevos,
                  // porque el auto-save periódico (timer 3s) pudo haber guardado pero el Reader
                  // no lo sabe y muestra datos viejos si recibe null.
                  final currentNote = _buildCurrentNote();
                  debugPrint('   ➡️ Navigator.pop con currentNote.id=${currentNote?.id}');
                  if (mounted) {
                    Navigator.pop(context, currentNote);
                  }
                },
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
          // Título editable — grande, sin borde, como documento
          Expanded(
            child: TextField(
              controller: titleController,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Sin título',
                hintStyle: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              maxLines: 1,
            ),
          ),
          // Toggle visibilidad de Live Widgets
          Tooltip(
            message: _liveWidgetsVisible
                ? 'Ocultar widgets inteligentes'
                : 'Mostrar widgets inteligentes',
            child: SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 32, height: 32),
                splashRadius: 16,
                icon: Icon(
                  _liveWidgetsVisible
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  size: 18,
                  color: _liveWidgetsVisible
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                ),
                onPressed: () {
                  setState(() => _liveWidgetsVisible = !_liveWidgetsVisible);
                },
              ),
            ),
          ),
          const SizedBox(width: 2),
          // Indicador de estado del auto-save: dot (guardando) / checkmark (guardado)
          _buildSaveIndicator(colorScheme),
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
                  case 'save':
                    saveNote();
                    break;
                  case 'copy':
                    copyText(contentController.text);
                    break;
                  case 'delete':
                    _deleteNote();
                    break;
                }
              },
              itemBuilder: (context) => [
                if (!isEditing)
                  const PopupMenuItem(
                    value: 'save',
                    child: Row(
                      children: [
                        Icon(Icons.save_outlined, size: 20),
                        SizedBox(width: 8),
                        Text('Guardar'),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'copy',
                  child: const Row(
                    children: [
                      Icon(Icons.content_copy, size: 20),
                      SizedBox(width: 8),
                      Text('Copiar todo'),
                    ],
                  ),
                ),
                if (isEditing)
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

  /// Construye el indicador de estado del auto-guardado.
  /// - [unsaved]: puntito azul brillante cuando hay cambios sin guardar
  /// - [saved]: checkmark verde que aparece brevemente al completar el guardado
  /// - [none]: nada (desaparece tras 1.5s del checkmark o cuando no hay cambios)
  Widget _buildSaveIndicator(ColorScheme colorScheme) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: SizedBox(
        key: ValueKey(_saveIndicatorState),
        width: 20,
        height: 20,
        child: Align(
          child: _buildSaveIndicatorIcon(colorScheme),
        ),
      ),
    );
  }

  Widget _buildSaveIndicatorIcon(ColorScheme colorScheme) {
    switch (_saveIndicatorState) {
      case _SaveIndicatorState.unsaved:
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.4),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      case _SaveIndicatorState.saved:
        return Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: colorScheme.primary,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.4),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(
            Icons.check,
            size: 14,
            color: colorScheme.onPrimary,
          ),
        );
      case _SaveIndicatorState.none:
        return const SizedBox.shrink();
    }
  }

  // ── Línea de acento cromático (continuidad con Home) ──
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

  // ── Indicador de tamaño de nota ──
  String _formatCharCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M caracteres';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K caracteres';
    if (count == 1) return '1 carácter';
    return '$count caracteres';
  }

  Widget _buildSizeIndicator(ColorScheme colorScheme, bool isKeyboardVisible, int charCount) {
    if (isKeyboardVisible || charCount == 0) return const SizedBox.shrink();

    final hasWarning = charCount > 20000;
    final hasSevereWarning = charCount > 50000;

    return Padding(
      padding: const EdgeInsets.fromLTRB(52, 4, 24, 0),
      child: Row(
        children: [
          // Warning icon si aplica
          if (hasSevereWarning)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 14,
                color: colorScheme.error.withValues(alpha: 0.7),
              ),
            )
          else if (hasWarning)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Icon(
                Icons.description_outlined,
                size: 14,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          // Char count
          Text(
            _formatCharCount(charCount),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: hasSevereWarning
                  ? colorScheme.error.withValues(alpha: 0.7)
                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
            ),
          ),
          const Spacer(),
          // Warning text
          if (hasWarning && !hasSevereWarning)
            Text(
              'Nota extensa',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
              ),
            ),
          if (hasSevereWarning)
            Text(
              'Algunas funciones podrían ser más lentas',
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.error.withValues(alpha: 0.7),
              ),
            ),
        ],
      ),
    );
  }

  /// Construye el área de Live Widgets entre el header y el contenido.
  Widget _buildLiveWidgetsArea(ColorScheme colorScheme) {
    if (!_liveWidgetsVisible) return const SizedBox.shrink();
    return LiveWidgetsArea(
      key: const ValueKey('live_widgets_area'),
      results: _liveNoteResults,
      colorScheme: colorScheme,
      onWidgetTap: _onLiveWidgetTap,
    );
  }

  /// Maneja el tap en un Live Widget.
  /// Inserta el contenido relevante en el texto en la posición del cursor.
  void _onLiveWidgetTap(LiveNoteResult result) {
    String textToInsert;

    switch (result.type) {
      case LiveNoteType.calculator:
        final calc = result.data as CalculatorResult?;
        if (calc == null) return;
        textToInsert = ' = ${calc.formattedResult}';
        break;
      case LiveNoteType.reminder:
        final reminder = result.data as ReminderResult?;
        if (reminder == null || reminder.items.isEmpty) return;
        textToInsert = ' 📅 ${reminder.items.first.formattedDate}';
        break;
      case LiveNoteType.checklist:
        // Solo mostrar progreso informativo, sin modificar el texto
        final checklist = result.data as ChecklistResult?;
        if (checklist == null) return;
        final pct = checklist.totalCount > 0
            ? '${(checklist.completedCount / checklist.totalCount * 100).round()}%'
            : '0%';
        textToInsert = ' ✅ $pct (${checklist.completedCount}/${checklist.totalCount})';
        break;
      case LiveNoteType.url:
        final url = result.data as UrlResult?;
        if (url == null || url.urls.isEmpty) return;
        textToInsert = ' ${url.urls.first}';
        break;
      case LiveNoteType.phone:
        final phone = result.data as PhoneResult?;
        if (phone == null || phone.phoneNumbers.isEmpty) return;
        textToInsert = ' ${phone.phoneNumbers.first}';
        break;
      case LiveNoteType.email:
        final email = result.data as EmailResult?;
        if (email == null || email.emails.isEmpty) return;
        textToInsert = ' ${email.emails.first}';
        break;
      case LiveNoteType.numberedList:
        final numbered = result.data as NumberedListResult?;
        if (numbered == null) return;
        textToInsert = ' 📋 ${numbered.completedCount}/${numbered.totalCount}';
        break;
      default:
        textToInsert = ' ${result.title}';
    }

    final pos = contentController.selection.baseOffset;
    final current = contentController.text;
    if (pos >= 0 && pos <= current.length) {
      contentController.text = '${current.substring(0, pos)}$textToInsert${current.substring(pos)}';
      contentController.selection = TextSelection.collapsed(offset: pos + textToInsert.length);
    } else {
      contentController.text = '$current$textToInsert';
      contentController.selection = TextSelection.collapsed(offset: contentController.text.length);
    }
    _contentFocusNode.requestFocus();
    _markUnsaved();
  }

  // ── Separador con gradiente (mismo que Reader) ──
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

  // Footer reemplazado por HomeNavigationBar (ver bottomNavigationBar en build)

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 100;

    // Scroll physics: Bouncing en iOS, Clamping en Android
    final scrollPhysics = Platform.isIOS
        ? const BouncingScrollPhysics()
        : const ClampingScrollPhysics();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          debugPrint('📝 [POP SCOPE] _hasUnsavedChanges=$_hasUnsavedChanges, isEditing=$isEditing');
          // Si es nota nueva con contenido, guardar primero
          if (!isEditing && contentController.text.trim().isNotEmpty) {
            await saveNote();
            return;
          }
          // Auto-guardar antes de salir si hay cambios
          if (_hasUnsavedChanges) {
            await _performAutoSave();
          }
          if (isEditing) {
            // SIEMPRE retornar la nota actual, incluso si no hubo cambios nuevos
            final currentNote = _buildCurrentNote();
            debugPrint('   ➡️ Navigator.pop (PopScope) con currentNote.id=${currentNote?.id}');
            Navigator.pop(context, currentNote);
          } else {
            Navigator.popUntil(context, (route) => route.isFirst);
          }
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        // IMPORTANTE: No ocultar navbar al abrir teclado y desactivar
        // el resize automático del Scaffold. Ambos causan cambios de layout
        // que interrumpen la animación del teclado y lo cierran.
        // La altura del teclado se maneja manualmente con viewInsets.bottom.
        resizeToAvoidBottomInset: false,
        bottomNavigationBar: HomeNavigationBar(
          key: const ValueKey('navbar_visible'),
          currentIndex: -1,
          items: _editorNavItems,
          onItemSelected: _onEditorNavItemSelected,
        ),
        body: SafeArea(
          child: Column(
            children: [
              // ── 1. Header animado ──
              FadeTransition(
                opacity: _headerFade,
                child: SlideTransition(
                  position: _headerSlide,
                  child: _buildHeaderRow(colorScheme),
                ),
              ),

              // ── 2. Acento cromático ──
              FadeTransition(
                opacity: _headerFade,
                child: _buildColorAccent(colorScheme),
              ),

              // ── 3. Separador con gradiente ──
              FadeTransition(
                opacity: _contentFade,
                child: _buildGradientDivider(colorScheme),
              ),

              // ── 3b. Indicador de tamaño + advertencias ──
              // ValueListenableBuilder evita rebuild del árbol completo
              // cuando solo cambia el contador de caracteres.
              ValueListenableBuilder<int>(
                valueListenable: _charCountNotifier,
                builder: (context, charCount, _) {
                  return _buildSizeIndicator(
                    colorScheme, isKeyboardVisible, charCount,
                  );
                },
              ),

              // ── 4. LIVE WIDGETS: tarjetas inteligentes entre header y texto ──
              // Siempre visibles, incluso cuando el teclado está abierto.
              // Animación: Fade + Slide + Scale con AnimatedSwitcher (250ms).
              _buildLiveWidgetsArea(colorScheme),

              // ── 5. Contenido editable (scrollable + animado) ──
              // GestureDetector envuelve el área para re-enfocar el TextField
              // al tocar fuera de él, asegurando que el teclado se reactive.
              // La Key fija evita que Expanded sea recreado cuando el Column
              // cambia sus hijos (LiveWidgets ↔ Toolbar) al aparecer/ocultar teclado.
              Expanded(
                key: const ValueKey('editor_content_area'),
                child: FadeTransition(
                  opacity: _contentFade,
                  child: SlideTransition(
                    position: _contentSlide,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: () => _contentFocusNode.requestFocus(),
                      child: Scrollbar(
                        thumbVisibility: false,
                        interactive: true,
                        radius: const Radius.circular(20),
                        controller: _scrollController,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: scrollPhysics,
                          padding: EdgeInsets.only(
                            left: 52,
                            right: 20,
                            top: 12,
                            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                          ),
                          child: TextField(
                            controller: contentController,
                            focusNode: _contentFocusNode,
                            maxLines: null,
                            textInputAction: TextInputAction.newline,
                            style: TextStyle(
                              fontSize: 18,
                              height: 1.7,
                              letterSpacing: 0.15,
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Escribe tu apunte aquí...',
                              hintStyle: TextStyle(
                                fontSize: 18,
                                height: 1.7,
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.4),
                              ),
                              border: InputBorder.none,
                              fillColor: Colors.transparent,
                              filled: true,
                              isCollapsed: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ── 6. Toolbar de formato sobre el teclado ──
              // Aparece solo cuando el teclado está visible, justo encima de éste.
              if (isKeyboardVisible)
                FormattingToolbar(
                  key: const ValueKey('formatting_toolbar'),
                  controller: contentController,
                  focusNode: _contentFocusNode,
                  colorScheme: colorScheme,
                ),

              // ── 7. Footer eliminado → se usa bottomNavigationBar ──
            ],
          ),
        ),
      ),
    );
  }

}
