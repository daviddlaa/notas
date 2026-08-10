import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

// ─── NavBarItem ─── Dato público para configurar items de la barra ────────

/// Configuración de un item individual para [HomeNavigationBar].
class NavBarItem {
  final IconData icon;
  final String label;
  final bool isProminent;

  const NavBarItem({
    required this.icon,
    required this.label,
    this.isProminent = false,
  });
}

// ─── HomeNavigationBar ─── Barra flotante con N items + etiquetas ──────────

/// Barra flotante premium con N items, etiquetas y animación scale.
///
/// Por defecto usa los 4 items de Home (Inicio, Nueva, QR, Ajustes).
/// Se puede personalizar con [items] desde otras pantallas.
class HomeNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onItemSelected;
  final List<NavBarItem>? items;

  const HomeNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onItemSelected,
    this.items,
  });

  /// Items por defecto para la pantalla Home.
  static const List<NavBarItem> defaultItems = [
    NavBarItem(icon: CupertinoIcons.home, label: 'Inicio'),
    NavBarItem(
      icon: CupertinoIcons.add,
      label: 'Nueva',
      isProminent: true,
    ),
    NavBarItem(icon: CupertinoIcons.qrcode_viewfinder, label: 'QR'),
    NavBarItem(icon: CupertinoIcons.gear, label: 'Ajustes'),
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    final barWidth = (screenWidth * 0.88).clamp(0.0, 430.0);
    final navItems = items ?? defaultItems;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Espaciado inferior (reemplaza SafeArea + Padding)
        SizedBox(height: bottomInset > 0 ? bottomInset + 16 : 20),
        // Barra flotante (centrada por Column.crossAxisAlignment)
        Container(
          width: barWidth,
          height: 68,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: List.generate(
              navItems.length,
              (i) => Expanded(
                child: _NavBarItem(
                  icon: navItems[i].icon,
                  label: navItems[i].label,
                  isActive: currentIndex == i,
                  onTap: () => onItemSelected(i),
                  colorScheme: colorScheme,
                  isProminent: navItems[i].isProminent,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─── _NavBarItem ─── Ítem individual con animación scale + etiqueta ─────────

class _NavBarItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final ColorScheme colorScheme;
  final bool isProminent;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.colorScheme,
    this.isProminent = false,
  });

  @override
  State<_NavBarItem> createState() => _NavBarItemState();
}

class _NavBarItemState extends State<_NavBarItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scaleCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.90), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 0.90, end: 1.10), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.10, end: 1.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: _scaleCtrl,
      curve: Curves.easeOutBack,
    ));
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    _scaleCtrl.forward(from: 0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (context, child) => Transform.scale(
        scale: _scaleAnim.value,
        child: child,
      ),
      child: InkWell(
        onTap: _handleTap,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icono
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                width: widget.isProminent ? 42 : 36,
                height: widget.isProminent ? 42 : 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.isProminent
                      ? widget.colorScheme.primary
                      : widget.isActive
                          ? widget.colorScheme.primaryContainer
                          : Colors.transparent,
                ),
                child: Icon(
                  widget.icon,
                  size: widget.isProminent ? 24 : 20,
                  color: widget.isProminent
                      ? widget.colorScheme.onPrimary
                      : widget.isActive
                          ? widget.colorScheme.primary
                          : widget.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              // Etiqueta
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight:
                      widget.isActive ? FontWeight.w600 : FontWeight.w400,
                  color: widget.isActive
                      ? widget.colorScheme.primary
                      : widget.colorScheme.onSurfaceVariant,
                ),
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
