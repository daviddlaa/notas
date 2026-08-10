import 'package:flutter/material.dart';

import '../models/live_note_result.dart';
import 'shopping_summary_card.dart';
import 'calculator_summary_card.dart';
import 'checklist_summary_card.dart';
import 'reminder_summary_card.dart';
import 'contact_summary_card.dart';
import 'url_summary_card.dart';
import 'phone_summary_card.dart';
import 'email_summary_card.dart';
import 'ocr_summary_card.dart';
import 'pdf_summary_card.dart';
import 'ai_summary_card.dart';
import 'numbered_list_summary_card.dart';

/// Contenedor superior animado que muestra tarjetas inteligentes (Live Widgets)
/// entre el encabezado del editor y el campo de texto.
///
/// ## Comportamiento
/// - Aparece/desaparece con [AnimatedSwitcher] + Fade + Slide (250ms).
/// - Las tarjetas se muestran en scroll horizontal con separación de 12px.
/// - Cada tarjeta entra con Fade + Slide + Scale individual.
/// - Si no hay resultados, el área se reduce a [SizedBox.shrink].
/// - Si [onWidgetTap] no es nulo, las tarjetas son interactivas (táctiles).
///
/// ## Arquitectura
/// Cada [LiveNoteType] tiene su propio widget independiente.
/// La asignación se hace mediante switch — sin if gigantes, sin hardcode.
///
/// ## Tipos soportados (futuro)
/// shopping • calculator • checklist • reminder • contact
/// url • phone • email • ocr • pdf • ai
class LiveWidgetsArea extends StatelessWidget {
  /// Resultados del Live Notes Engine a mostrar.
  final List<LiveNoteResult> results;

  /// Esquema de colores Material Design 3.
  final ColorScheme colorScheme;

  /// Callback opcional cuando se toca una tarjeta.
  /// Si es nulo, las tarjetas no son interactivas (modo lector).
  final void Function(LiveNoteResult result)? onWidgetTap;

  const LiveWidgetsArea({
    super.key,
    required this.results,
    required this.colorScheme,
    this.onWidgetTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.15),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOut,
          )),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
      child: results.isEmpty
          ? const SizedBox.shrink(key: ValueKey('live_widgets_empty'))
          : _buildCardList(context),
    );
  }

  Widget _buildCardList(BuildContext context) {
    final sortedResults = List<LiveNoteResult>.from(results)
      ..sort((a, b) => a.priority.compareTo(b.priority));

    return Padding(
      key: const ValueKey('live_widgets_content'),
      padding: const EdgeInsets.fromLTRB(16, 6, 0, 6),
      child: SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: sortedResults.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            return _AnimatedCardWrapper(
              index: index,
              child: _buildWidgetForResult(sortedResults[index]),
            );
          },
        ),
      ),
    );
  }

  /// Asigna cada [LiveNoteType] a su widget correspondiente.
  ///
  /// Mantener este switch actualizado al agregar nuevos detectores.
  /// Si [onWidgetTap] está definido, envuelve cada tarjeta en un [InkWell]
  /// para hacerla interactiva (táctil) en el editor.
  Widget _buildWidgetForResult(LiveNoteResult result) {
    Widget card;

    switch (result.type) {
      case LiveNoteType.shopping:
        card = ShoppingSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.calculator:
        card = CalculatorSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.checklist:
        card = ChecklistSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.reminder:
        card = ReminderSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.contact:
        card = ContactSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.url:
        card = UrlSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.phone:
        card = PhoneSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.email:
        card = EmailSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.ocr:
        card = OcrSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.pdf:
        card = PdfSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.ai:
        card = AiSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
      case LiveNoteType.numberedList:
        card = NumberedListSummaryCard(
          result: result,
          colorScheme: colorScheme,
        );
    }

    // Si hay callback, envolver en InkWell para interacción táctil.
    // ShoppingSummaryCard ya maneja su propio onTap (copia total al clipboard),
    // así que no se envuelve para evitar doble acción.
    if (onWidgetTap != null && result.type != LiveNoteType.shopping) {
      card = InkWell(
        onTap: () => onWidgetTap!(result),
        borderRadius: BorderRadius.circular(10),
        splashColor: colorScheme.primary.withValues(alpha: 0.1),
        highlightColor: colorScheme.primary.withValues(alpha: 0.05),
        child: card,
      );
    }

    return card;
  }
}

/// Envoltura animada para cada tarjeta individual.
///
/// Aplica Fade + Slide + Scale con un ligero retraso escalonado
/// basado en [index] para una entrada progresiva y natural.
class _AnimatedCardWrapper extends StatefulWidget {
  final int index;
  final Widget child;

  const _AnimatedCardWrapper({
    required this.index,
    required this.child,
  });

  @override
  State<_AnimatedCardWrapper> createState() => _AnimatedCardWrapperState();
}

class _AnimatedCardWrapperState extends State<_AnimatedCardWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    // Stagger: cada tarjeta se retrasa 60ms más que la anterior
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: widget.child,
        ),
      ),
    );
  }
}
