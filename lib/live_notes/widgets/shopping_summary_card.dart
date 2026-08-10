import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/live_note_result.dart';
import '../models/shopping_result.dart';

/// Tarjeta de resumen de compras — versión compacta premium.
///
/// Una sola fila: icono · "N ítems" · total (precio).
/// Sin título, sin lista expandible, sin redundancia.
/// Aparece con animación Fade + Slide + Scale.
class ShoppingSummaryCard extends StatefulWidget {
  final LiveNoteResult result;
  final ColorScheme colorScheme;

  const ShoppingSummaryCard({
    super.key,
    required this.result,
    required this.colorScheme,
  });

  @override
  State<ShoppingSummaryCard> createState() => _ShoppingSummaryCardState();
}

class _ShoppingSummaryCardState extends State<ShoppingSummaryCard>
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
      duration: const Duration(milliseconds: 200),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.10),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shopping = widget.result.data as ShoppingResult?;
    if (shopping == null || shopping.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: _buildCard(shopping),
        ),
      ),
    );
  }

  // ── Celda compacta: icono · items · total ──

  Widget _buildCard(ShoppingResult shopping) {
    final totalFormatted = _formatPrice(shopping.total, shopping.currency);
    final itemCount = shopping.items.length;
    final itemsLabel = itemCount == 1 ? '1 ítem' : '$itemCount ítems';

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      color: widget.colorScheme.primaryContainer,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Clipboard.setData(ClipboardData(text: totalFormatted));
          _showSnackBar('Total copiado: $totalFormatted');
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: 14,
                color: widget.colorScheme.onPrimaryContainer
                    .withValues(alpha: 0.7),
              ),
              const SizedBox(width: 6),
              Text(
                itemsLabel,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: widget.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                totalFormatted,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: widget.colorScheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatPrice(double value, String currency) {
    final formatted = value.toStringAsFixed(2);
    if (currency.isEmpty) return formatted;
    if (currency == '\$' || currency == '€' || currency == '£') {
      return '$currency$formatted';
    }
    return '$formatted $currency';
  }
}
