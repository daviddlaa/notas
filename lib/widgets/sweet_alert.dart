import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tipos de alerta disponibles
enum AlertType { success, error, warning, info }

/// Sistema de notificaciones estilo iPhone/iOS.
/// Muestra una alerta centrada con fondo semitransparente,
/// similar al UIAlertController nativo de iOS.
class SweetAlert {
  /// Muestra una alerta centrada tipo iPhone.
  ///
  /// [context] - Contexto de la pantalla actual
  /// [type] - Tipo de alerta (success, error, warning, info)
  /// [message] - Mensaje a mostrar
  /// [duration] - Duración en pantalla antes de auto-cerrar (default 2.5s)
  /// [actionLabel] - Texto del botón de acción (default "OK")
  static void show({
    required BuildContext context,
    required AlertType type,
    required String message,
    Duration duration = const Duration(milliseconds: 2500),
    String actionLabel = 'OK',
  }) {
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      barrierLabel: 'Cerrar alerta',
      builder: (ctx) => _SweetAlertDialog(
        type: type,
        message: message,
        duration: duration,
        actionLabel: actionLabel,
      ),
    );
  }
}

class _SweetAlertDialog extends StatefulWidget {
  final AlertType type;
  final String message;
  final Duration duration;
  final String actionLabel;

  const _SweetAlertDialog({
    required this.type,
    required this.message,
    this.duration = const Duration(milliseconds: 2500),
    this.actionLabel = 'OK',
  });

  @override
  State<_SweetAlertDialog> createState() => _SweetAlertDialogState();
}

class _SweetAlertDialogState extends State<_SweetAlertDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  /// Color principal de la app según el selector de colores
  Color get _appColor =>
      AppTheme.themeColors[AppTheme.currentColorIndex].color;

  /// Versión más clara del color app (para el fondo del icono)
  Color get _appColorLight => _appColor.withValues(alpha: 0.12);

  /// El icono y botón siempre usan el color principal de la app,
  /// armonizado con el selector de colores. Los iconos por tipo
  /// (check_circle, error, warning, info) dan la distinción semántica.
  Color get _iconColor => _appColor;
  Color get _buttonColor => _appColor;

  IconData get _icon {
    switch (widget.type) {
      case AlertType.success:
        return Icons.check_circle;
      case AlertType.error:
        return Icons.error;
      case AlertType.warning:
        return Icons.warning_amber_rounded;
      case AlertType.info:
        return Icons.info;
    }
  }

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();

    // Auto-dismiss después de la duración
    Future.delayed(widget.duration, () {
      if (mounted) {
        // Animación de salida rápida
        _controller.reverse().then((_) {
          if (mounted) Navigator.of(context).pop();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    // iPhone-style alerts max width ~270
    final maxWidth = screenSize.width > 320 ? 270.0 : screenSize.width * 0.85;

    return Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _fadeAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: child,
            ),
          );
        },
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: maxWidth,
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 40,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 28),

                // Icono con círculo de fondo sutil
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _appColorLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _icon,
                    color: _iconColor,
                    size: 36,
                  ),
                ),

                const SizedBox(height: 16),

                // Mensaje
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF1C1C1E),
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      height: 1.4,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Divisor fino estilo iOS
                Container(
                  height: 1,
                  color: const Color(0xFFE5E5EA),
                ),

                // Botón de acción (usa el color de la app)
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: TextButton(
                    onPressed: () {
                      _controller.reverse().then((_) {
                        if (mounted) Navigator.of(context).pop();
                      });
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: _buttonColor,
                      textStyle: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                    ),
                    child: Text(widget.actionLabel),
                  ),
                ),

                // Espaciado de seguridad para teclado
                if (MediaQuery.of(context).viewInsets.bottom > 0)
                  SizedBox(
                    height: MediaQuery.of(context).viewInsets.bottom,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
