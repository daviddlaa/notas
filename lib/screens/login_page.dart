import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/auth_service.dart';

class LoginPage extends StatefulWidget {
  final Function(int) onColorChanged;

  const LoginPage({
    super.key,
    required this.onColorChanged,
  });

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _didSucceed = false;
  String? _errorMessage;
  bool _showEmailForm = false;

  // ── Entrance Animation ──
  late AnimationController _entranceCtrl;
  late Animation<double> _logoFade;
  late Animation<double> _titleFade;
  late Animation<double> _subtitleFade;
  late Animation<double> _googleBtnFade;
  late Animation<Offset> _googleBtnSlide;
  late Animation<double> _bottomFade;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    // Staggered intervals: logo → title → subtitle → google → bottom
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.00, 0.30, curve: Curves.easeOut),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.15, 0.45, curve: Curves.easeOut),
      ),
    );

    _subtitleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.25, 0.55, curve: Curves.easeOut),
      ),
    );

    _googleBtnFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.40, 0.75, curve: Curves.easeOut),
      ),
    );
    _googleBtnSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.40, 0.75, curve: Curves.easeOut),
      ),
    );

    _bottomFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.60, 0.95, curve: Curves.easeOut),
      ),
    );

    _entranceCtrl.forward();

    // Pre-calentar GoogleSignIn/Firebase para acelerar el primer toque.
    AuthService.warmUp();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────
  //  Existing logic – UNCHANGED
  // ─────────────────────────────────────────────

  Future<void> _handleAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor completa todos los campos';
      });
      return;
    }

    if (!AuthService.firebaseAvailable) {
      setState(() {
        _errorMessage =
            'El servicio de autenticación no está disponible. Revisa tu conexión.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final User? user = _isSignUp
          ? await AuthService.signUpWithEmail(email, password)
          : await AuthService.signInWithEmail(email, password);

      // La navegación a HomePage la maneja el auth gate en main.dart.
      if (user != null) {
        _didSucceed = true;
      } else if (mounted) {
        setState(() {
          _errorMessage =
              'No se pudo iniciar sesión. Verifica tu conexión e inténtalo de nuevo.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = AuthService.mapAuthError(e);
        });
      }
    } finally {
      // Si hubo éxito no se resetea el estado de carga: el auth gate
      // desmonta esta pantalla de inmediato, evitando el parpadeo.
      if (mounted && !_didSucceed) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
      _isGoogleLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await AuthService.signInWithGoogle();
      // user == null significa que el usuario canceló el picker de Google:
      // no se muestra ningún error. La navegación la maneja el auth gate.
      if (user != null) {
        debugPrint('Google sign-in OK: ${user.uid}');
        _didSucceed = true;
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = AuthService.mapAuthError(e);
        });
      }
    } finally {
      if (mounted && !_didSucceed) {
        setState(() {
          _isLoading = false;
          _isGoogleLoading = false;
        });
      }
    }
  }

  // ─────────────────────────────────────────────
  //  Build
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24, 16, 24, bottomInset + 24),
              child: Column(
                children: [
                  // ── Top spacer ──
                  SizedBox(
                    height: mediaQuery.size.height * 0.08,
                  ),

                  // ── Logo ──
                  FadeTransition(
                    opacity: _logoFade,
                    child: Image.asset(
                      'assets/launcher.png',
                      width: 100,
                      height: 100,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Title ──
                  FadeTransition(
                    opacity: _titleFade,
                    child: Text(
                      'Mis Apuntes',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ── Subtitle ──
                  FadeTransition(
                    opacity: _subtitleFade,
                    child: Text(
                      'Tus ideas, siempre contigo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),

                  const SizedBox(height: 48),

                  // ── Google Sign-in Button (MD3) ──
                  FadeTransition(
                    opacity: _googleBtnFade,
                    child: SlideTransition(
                      position: _googleBtnSlide,
                      child: Semantics(
                        label: 'Continuar con Google',
                        button: true,
                        enabled: !_isLoading,
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isLoading ? null : _handleGoogleSignIn,
                              borderRadius: BorderRadius.circular(16),
                              splashColor:
                                  colorScheme.primary.withValues(alpha: 0.08),
                              highlightColor:
                                  colorScheme.primary.withValues(alpha: 0.04),
                              hoverColor:
                                  colorScheme.primary.withValues(alpha: 0.04),
                              focusColor:
                                  colorScheme.primary.withValues(alpha: 0.12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: colorScheme.brightness == Brightness.light
                                      ? Colors.white
                                      : colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.5),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.04),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    SvgPicture.asset(
                                      'assets/branding/google/google_logo.svg',
                                      width: 22,
                                      height: 22,
                                      semanticsLabel: 'Google',
                                    ),
                                    const SizedBox(width: 14),
                                    Text(
                                      'Continuar con Google',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface,
                                        letterSpacing: 0.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── Separator ──
                  FadeTransition(
                    opacity: _bottomFade,
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1,
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'o',
                            style: TextStyle(
                              fontSize: 13,
                              letterSpacing: 1,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1,
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.35),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── Email Toggle + Form ──
                  FadeTransition(
                    opacity: _bottomFade,
                    child: Column(
                      children: [
                        // Text button to reveal form
                        if (!_showEmailForm)
                          SizedBox(
                            height: 48, // min touch target
                            child: TextButton(
                              onPressed: () {
                                setState(() {
                                  _showEmailForm = true;
                                });
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: colorScheme.primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                              ),
                              child: const Text(
                                'Usar correo electrónico',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),

                        // Animated form
                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          alignment: Alignment.topCenter,
                          child: _showEmailForm
                              ? _buildEmailForm(colorScheme)
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),

                  // ── Bottom spacer ──
                  SizedBox(
                    height: mediaQuery.size.height * 0.06,
                  ),
                ],
              ),
            ),
          ),

          // ── Full-screen loading overlay ──
          AnimatedOpacity(
            opacity: _isLoading ? 1 : 0,
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            child: IgnorePointer(
              ignoring: !_isLoading,
              child: _isLoading
                  ? _buildLoadingOverlay(colorScheme)
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  /// Overlay modal que cubre toda la pantalla durante la autenticación:
  /// bloquea la UI, evita doble tap y da feedback claro mientras avanza.
  Widget _buildLoadingOverlay(ColorScheme colorScheme) {
    final message = _isGoogleLoading
        ? 'Conectando…'
        : _isSignUp
            ? 'Registrando…'
            : 'Iniciando sesión…';

    return ColoredBox(
      color: colorScheme.scrim.withValues(alpha: 0.5),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 40),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Flexible(
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Email form (collapsible)
  // ─────────────────────────────────────────────

  Widget _buildEmailForm(ColorScheme colorScheme) {
    return Column(
      children: [
        const SizedBox(height: 8),
        // Email
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'Correo electrónico',
            prefixIcon: const Icon(CupertinoIcons.mail, size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Password
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _handleAuth(),
          decoration: InputDecoration(
            labelText: 'Contraseña',
            prefixIcon: const Icon(CupertinoIcons.lock, size: 20),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? CupertinoIcons.eye
                    : CupertinoIcons.eye_slash,
                size: 20,
              ),
              onPressed: () {
                setState(() {
                  _obscurePassword = !_obscurePassword;
                });
              },
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Error
        if (_errorMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: colorScheme.onErrorContainer,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
        ],
        // Auth button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleAuth,
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              _isSignUp ? 'Registrarse' : 'Iniciar sesión',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        // Cancel / collapse
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: TextButton(
            onPressed: () {
              setState(() {
                _showEmailForm = false;
                _errorMessage = null;
              });
            },
            child: Text(
              'Cancelar',
              style: TextStyle(
                fontSize: 13,
                color:
                    colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      ],
    );
  }
}


