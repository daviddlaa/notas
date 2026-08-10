// ignore_for_file: avoid_print, prefer_final_fields, use_build_context_synchronously

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/note.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/home_navigation_bar.dart';
import '../widgets/note_card.dart';
import '../widgets/sweet_alert.dart';
import 'note_editor_page.dart';
import 'note_reader_page.dart';
import 'qr_scanner_page.dart';
import 'share_dialog_page.dart';

/// Widget separado para el selector de color con estado propio
class _ColorSelectorWidget extends StatefulWidget {
  final int initialIndex;
  final Function(int) onColorSelected;
  final ColorScheme colorScheme;

  const _ColorSelectorWidget({
    required this.initialIndex,
    required this.onColorSelected,
    required this.colorScheme,
  });

  @override
  State<_ColorSelectorWidget> createState() => _ColorSelectorWidgetState();
}

class _ColorSelectorWidgetState extends State<_ColorSelectorWidget> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    // Usar el índice inicial capturado al crear el widget
    _selectedIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutBack,
        builder: (context, value, child) =>
            Transform.scale(scale: value, child: child),
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          constraints: const BoxConstraints(maxHeight: 500),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Color',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: widget.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: List.generate(
                    AppTheme.themeColors.length,
                    (index) => TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: Duration(milliseconds: 200 + (index * 50)),
                      curve: Curves.easeOut,
                      builder: (context, value, child) =>
                          Transform.scale(scale: value, child: child),
                      child: GestureDetector(
                        onTap: () async {
                          // Actualizar el estado local
                          setState(() {
                            _selectedIndex = index;
                          });
                          // Notificar al widget padre
                          widget.onColorSelected(index);
                          // Esperar animación
                          await Future.delayed(
                            const Duration(milliseconds: 350),
                          );
                          if (mounted) Navigator.pop(context);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.themeColors[index].color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedIndex == index
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.themeColors[index].color
                                    .withValues(alpha: 0.4),
                                blurRadius: _selectedIndex == index ? 10 : 4,
                                spreadRadius: _selectedIndex == index ? 2 : 0,
                              ),
                            ],
                          ),
                          child: _selectedIndex == index
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    AppTheme.themeColors[_selectedIndex].name,
                    key: ValueKey('color-$_selectedIndex'),
                    style: TextStyle(
                      fontSize: 14,
                      color: widget.colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final Function(int) onColorChanged;
  final String? sharedText;
  final VoidCallback? onSharedTextHandled;
  final User? user;

  const HomePage({
    super.key,
    required this.onColorChanged,
    this.sharedText,
    this.onSharedTextHandled,
    this.user,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Note> _notes = [];
  List<Note> _filteredNotes = [];
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();
  double _scrollPosition = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showPinnedOnly = false; // Filtrar solo favoritos
  int? _highlightedNoteId; // ID de nota recién creada (para animación sutil)
  int _currentNavIndex = 0; // Índice activo del Navigation Bar

  @override
  void initState() {
    super.initState();
    // Escuchar cambios de color global para actualizar la UI
    AppTheme.colorNotifier.addListener(_onColorChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadInitialData();
      _handleSharedText();
    });
  }

  // Carga inicial secuenciada: sube pendientes, sincroniza desde cloud, luego UI
  Future<void> _loadInitialData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      // 1. Subir notas pendientes a Firebase
      if (user != null) {
        await StorageService.syncPendingNotes();
      }

      // 2. Sincronizar desde Firebase (merge no destructivo)
      if (user != null) {
        await StorageService.syncFromCloud();
      }

      // 3. Cargar notas definitivas desde SQLite (un solo setState)
      final notes = await StorageService.getNotes();

      if (!mounted) return;
      setState(() {
        _notes = notes;
        _isLoading = false;
      });

      _scrollController.addListener(_saveScrollPosition);
      _restoreScrollPosition();
    } catch (e) {
      debugPrint('Error en carga inicial: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _onColorChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _handleSharedText() async {
    if (widget.sharedText != null && widget.sharedText!.isNotEmpty) {
      // Abrir dialogo de compartir con opciones
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ShareDialogPage(sharedText: widget.sharedText!),
        ),
      );
      // Si se guardó correctamente, actualizar notas
      if (result == true) {
        final notes = await StorageService.getNotes();
        setState(() {
          _notes = notes;
          if (_searchQuery.isNotEmpty) {
            _filteredNotes = notes
                .where(
                  (note) =>
                      note.title.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ) ||
                      note.content.toLowerCase().contains(
                        _searchQuery.toLowerCase(),
                      ),
                )
                .toList();
          }
        });
        // Mostrar mensaje de éxito
        if (mounted) {
          SweetAlert.show(
            context: context,
            type: AlertType.success,
            message: '✓ Guardado exitosamente',
          );
        }
      }
      // Notificar que se manejó el texto compartido
      widget.onSharedTextHandled?.call();
    }
  }

  @override
  void dispose() {
    AppTheme.colorNotifier.removeListener(_onColorChanged);
    _scrollController.removeListener(_saveScrollPosition);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _saveScrollPosition() {
    if (_scrollController.hasClients) {
      _scrollPosition = _scrollController.offset;
    }
  }

  void _restoreScrollPosition() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients && _scrollPosition > 0) {
        final maxScroll = _scrollController.position.maxScrollExtent;
        final targetPosition = _scrollPosition.clamp(0.0, maxScroll);
        _scrollController.jumpTo(targetPosition);
      }
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() {
      _searchQuery = query;
    });

    if (query.isEmpty) {
      setState(() {
        _filteredNotes = [];
      });
      return;
    }

    final results = await StorageService.searchNotes(query);
    setState(() {
      _filteredNotes = results;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _filteredNotes = [];
    });
  }

  // Alternar anclar/desanclar nota
  Future<void> _togglePinNote(Note note) async {
    // Regla de negocio: máximo 4 notas fijadas
    if (!note.isPinned) {
      final pinnedCount = _notes.where((n) => n.isPinned).length;
      if (pinnedCount >= 4) {
        if (mounted) {
          await showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Máximo de notas fijadas'),
              content: const Text(
                'Solo puedes mantener hasta 4 notas fijadas.\nDesfija una nota para poder fijar otra.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Aceptar'),
                ),
              ],
            ),
          );
        }
        return; // Cancelar la operación
      }
    }

    await StorageService.togglePinned(note);
    final notes = await StorageService.getNotes();
    setState(() {
      _notes = notes;
      if (_searchQuery.isNotEmpty) {
        _filteredNotes = notes
            .where(
              (note) =>
                  note.title.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ) ||
                  note.content.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ),
            )
            .toList();
      }
    });
    // Mostrar feedback usando el color de la app
    if (mounted) {
      SweetAlert.show(
        context: context,
        type: AlertType.success,
        message: note.isPinned
            ? 'Desanclado de favoritos'
            : '✨ Anclado a favoritos',
      );
    }
  }

  // Mostrar menú contextual para nota
  void _showNoteOptions(BuildContext context, Note note) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(CupertinoIcons.eye),
              title: const Text('Ver nota'),
              onTap: () {
                Navigator.pop(context);
                _navigateToNote(note);
              },
            ),
            ListTile(
              leading: const Icon(CupertinoIcons.trash, color: Colors.red),
              title: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _deleteNote(note);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _deleteNote(Note note) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Apunte'),
        content: const Text(
          '¿Estás seguro de que quieres eliminar este apunte?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && note.id != null) {
      await StorageService.deleteNote(note.id!);
      final notes = await StorageService.getNotes();
      setState(() {
        _notes = notes;
        if (_searchQuery.isNotEmpty) {
          _filteredNotes = notes
              .where(
                (note) =>
                    note.title.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ||
                    note.content.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
              )
              .toList();
        }
      });
      return true;
    }
    return false;
  }

  Future<void> _navigateToScanner() async {
    _saveScrollPosition();
    final result = await Navigator.push<Note>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerPage()),
    );
    if (result != null) {
      // Recargar notas
      final notes = await StorageService.getNotes();
      setState(() {
        _notes = notes;
        if (_searchQuery.isNotEmpty) {
          _filteredNotes = notes
              .where(
                (note) =>
                    note.title.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ||
                    note.content.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
              )
              .toList();
        }
      });

      // Navegar al visor de la nota importada
      await Navigator.push(context, NoteReaderPage.fadeScaleRoute(result));

      // Recargar notas por si se modificaron en el visor
      final updatedNotes = await StorageService.getNotes();
      setState(() {
        _notes = updatedNotes;
        if (_searchQuery.isNotEmpty) {
          _filteredNotes = updatedNotes
              .where(
                (note) =>
                    note.title.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ) ||
                    note.content.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
              )
              .toList();
        }
      });

      // Mostrar notificación de éxito
      if (mounted) {
        SweetAlert.show(
          context: context,
          type: AlertType.success,
          message: '✓ "${result.title}" importada correctamente',
        );
      }
    }
    _restoreScrollPosition();
  }

  Future<void> _navigateToNote(Note note) async {
    _saveScrollPosition();
    await Navigator.push(context, NoteReaderPage.fadeScaleRoute(note));
    final notes = await StorageService.getNotes();
    setState(() {
      _notes = notes;
      if (_searchQuery.isNotEmpty) {
        _filteredNotes = notes
            .where(
              (note) =>
                  note.title.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ) ||
                  note.content.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  ),
            )
            .toList();
      }
    });
    _restoreScrollPosition();
  }

  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Cerrar Sesión',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.signOut();
      // La vuelta al LoginPage la maneja el auth gate en main.dart,
      // que reacciona al cambio de estado de autenticación.
    }
  }

  void _showConfigSelector(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Capturar el índice actual al abrir el diálogo
    final initialIdx = AppTheme.currentColorIndex;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (ctx, animation, secondaryAnimation) {
        // Usar el widget separado con estado propio
        return _ColorSelectorWidget(
          initialIndex: initialIdx,
          onColorSelected: widget.onColorChanged,
          colorScheme: colorScheme,
        );
      },
    );
  }

  // ===== MANEJADOR DEL NAVIGATION BAR =====
  void _onNavItemSelected(int index) {
    setState(() {
      _currentNavIndex = index;
    });
    switch (index) {
      case 0: // Inicio
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
        break;
      case 1: // Nueva nota
        _createNewNote();
        break;
      case 2: // QR
        _navigateToScanner();
        break;
      case 3: // Ajustes
        _showConfigSelector(context);
        break;
    }
  }

  // ===== LÓGICA DE CREACIÓN DE NOTA (migrada del FAB) =====
  Future<void> _createNewNote() async {
    // Capturar ID máximo antes de crear para detectar la nota nueva
    final maxIdBefore = _notes.isEmpty
        ? 0
        : _notes.map((n) => n.id ?? 0).reduce((a, b) => a > b ? a : b);

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NoteEditorPage()),
    );
    // Resetear al volver del editor: scroll, búsqueda, filtros
    _searchController.clear();
    _searchQuery = '';
    _filteredNotes = [];
    final notes = await StorageService.getNotes();
    setState(() {
      _notes = notes;
      // Detectar nota recién creada para animación
      if (_notes.isNotEmpty) {
        final maxIdNow = _notes
            .map((n) => n.id ?? 0)
            .reduce((a, b) => a > b ? a : b);
        if (maxIdNow > maxIdBefore) {
          _highlightedNoteId = maxIdNow;
          // Limpiar highlight tras la animación
          Future.delayed(const Duration(milliseconds: 800), () {
            if (mounted) setState(() => _highlightedNoteId = null);
          });
        }
      }
    });
    // Scroll al inicio para mostrar la nota nueva
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void didUpdateWidget(HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSearching = _searchQuery.isNotEmpty;

    // Aplicar filtro de favoritos si está activo
    List<Note> filteredNotes;
    if (_showPinnedOnly) {
      filteredNotes = _notes.where((note) => note.isPinned).toList();
    } else if (isSearching) {
      filteredNotes = _filteredNotes;
    } else {
      filteredNotes = _notes.toList();
    }

    // Orden determinístico: favoritos → createdAt DESC → id DESC
    filteredNotes.sort((a, b) {
      if (a.isPinned && !b.isPinned) return -1;
      if (!a.isPinned && b.isPinned) return 1;
      // Orden secundario: fecha de creación descendente
      final dateA = DateTime.tryParse(a.createdAt) ?? DateTime(1970);
      final dateB = DateTime.tryParse(b.createdAt) ?? DateTime(1970);
      final cmp = dateB.compareTo(dateA);
      if (cmp != 0) return cmp;
      // Orden terciario: ID descendente (más reciente primero)
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });

    final displayNotes = filteredNotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mis Apuntes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _handleSignOut,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _performSearch,
              style: const TextStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Buscar notas...',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                prefixIcon: Icon(
                  CupertinoIcons.search,
                  color: Colors.grey.shade500,
                ),
                suffixIcon: isSearching
                    ? IconButton(
                        icon: Icon(
                          CupertinoIcons.xmark,
                          color: Colors.grey.shade500,
                          size: 20,
                        ),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayNotes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSearching
                              ? CupertinoIcons.search
                              : CupertinoIcons.doc_text,
                          size: 80,
                          color: colorScheme.primary.withValues(alpha: 0.3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isSearching
                              ? 'No se encontraron resultados'
                              : 'No hay apuntes',
                          style: TextStyle(
                            fontSize: 20,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (!isSearching) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Toca el botón + para crear uno',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      final notes = await StorageService.getNotes();
                      setState(() {
                        _notes = notes;
                        if (isSearching) {
                          _filteredNotes = notes
                              .where(
                                (note) =>
                                    note.title.toLowerCase().contains(
                                      _searchQuery.toLowerCase(),
                                    ) ||
                                    note.content.toLowerCase().contains(
                                      _searchQuery.toLowerCase(),
                                    ),
                              )
                              .toList();
                        }
                      });
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      itemCount: displayNotes.length,
                      itemBuilder: (context, index) {
                        final note = displayNotes[index];
                        return Dismissible(
                          key: Key('note_${note.id ?? index}'),
                          direction: DismissDirection.endToStart,
                          confirmDismiss: (direction) async {
                            return await _deleteNote(note);
                          },
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: Colors.red.shade400,
                            child: const Icon(
                              CupertinoIcons.trash,
                              color: Colors.white,
                            ),
                          ),
                          child: NoteCard(
                            note: note,
                            onTap: () => _navigateToNote(note),
                            onLongPress: () => _showNoteOptions(context, note),
                            onTogglePin: () => _togglePinNote(note),
                            isHighlighted: _highlightedNoteId == note.id,
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: HomeNavigationBar(
        currentIndex: _currentNavIndex,
        onItemSelected: _onNavItemSelected,
      ),
    );
  }
}
