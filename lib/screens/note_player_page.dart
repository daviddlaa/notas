import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/note.dart';

/// Pantalla de reproducción de notas.
/// Muestra el contenido de una nota en un formato de "teleprompter" con texto desplazable.
/// Permite al usuario controlar la velocidad de desplazamiento, el tamaño de la fuente
/// y pausar/reanudar la reproducción.
class NotePlayerPage extends StatefulWidget {
  /// La nota que se va a reproducir.
  final Note note;

  const NotePlayerPage({super.key, required this.note});

  @override
  State<NotePlayerPage> createState() => _NotePlayerPageState();
}

class _NotePlayerPageState extends State<NotePlayerPage>
    with SingleTickerProviderStateMixin {
  /// Controlador para la animación de desplazamiento del texto.
  late AnimationController _controller;

  /// La animación de desplazamiento del texto. Su valor cambia con el tiempo,
  /// controlando la posición horizontal del texto.
  late Animation<double> _animation;

  /// Indica si la reproducción está en curso (true) o pausada (false).
  bool _isPlaying = true;

  /// El tamaño de la fuente actual del texto.
  /// Se inicializa en [initState] usando [_maxFontSize].
  late double _fontSize;

  /// El tamaño mínimo permitido para la fuente.
  static const double _minFontSize = 20.0;

  /// El tamaño máximo permitido para la fuente.
  /// Se ajusta dinámicamente según la longitud del texto.
  late double _maxFontSize;

  /// La velocidad actual de desplazamiento del texto (1 = lento, 2 = normal, 3 = rápido).
  int _speed = 2; // Velocidad inicial 2x

  /// Función que detecta si el texto contiene caracteres emoji.
  /// Esto es útil porque los emojis a veces se renderizan con un ancho diferente,
  /// lo que puede afectar el cálculo del tamaño máximo de la fuente.
  bool _hasEmojis(String text) {
    final emojiRegex = RegExp(
      r'[\u{1F600}-\u{1F64F}\u{1F300}-\u{1F5FF}\u{1F680}-\u{1F6FF}\u{1F1E0}-\u{1F1FF}\u{2700}-\u{27BF}\u{1F900}-\u{1F9FF}\u{1F700}-\u{1F77F}\u{1F780}-\u{1F7FF}\u{1F800}-\u{1F8FF}]',
      unicode: true,
    );
    return emojiRegex.hasMatch(text);
  }

  /// Calcula el ancho real en píxeles que ocuparía un [text] dado un [fontSize].
  /// Utiliza [TextPainter] para medir el texto sin necesidad de renderizarlo en pantalla,
  /// lo cual es crucial para determinar el rango de desplazamiento de la animación.
  double _calculateTextWidth(String text, double fontSize) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 1.0,
          letterSpacing: 1,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr, // Asumiendo dirección de texto LTR
    )..layout(minWidth: 0, maxWidth: double.infinity);
    return textPainter.width;
  }

  @override
  void initState() {
    super.initState();
    // Forzar el modo landscape (horizontal) al entrar a esta pantalla,
    // para maximizar el espacio disponible para el texto.
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    // Inicializa el controlador de animación, el cual gestionará el progreso
    // de la animación del texto.
    _controller = AnimationController(
      vsync: this, // 'this' actúa como TickerProvider.
    );

    // Lógica para ajustar dinámicamente el tamaño máximo de la fuente ([_maxFontSize])
    // basándose en la longitud del contenido de la nota y la presencia de emojis.
    // Esto asegura que textos muy largos no resulten en un tamaño de fuente inmanejable.
    final contentLength = widget.note.content.length;
    double baseMaxFontSize = _hasEmojis(widget.note.content) ? 150.0 : 200.0;

    // Se reduce el tamaño máximo de la fuente para textos más largos
    // para asegurar que el texto sea legible y no desborde excesivamente.
    if (contentLength < 300) {
      _maxFontSize = baseMaxFontSize; // 150-200px para textos cortos
    } else if (contentLength < 500) {
      _maxFontSize = (baseMaxFontSize * 0.6).clamp(80.0, 120.0); // 80-120px
    } else if (contentLength < 800) {
      _maxFontSize = (baseMaxFontSize * 0.4).clamp(50.0, 80.0); // 50-80px
    } else {
      _maxFontSize = (baseMaxFontSize * 0.3).clamp(
        30.0,
        50.0,
      ); // 30-50px para textos muy largos
    }

    // El tamaño de fuente inicial se establece al tamaño máximo calculado,
    // ofreciendo la mayor visibilidad posible al inicio.
    _fontSize = _maxFontSize;

    // Configura los parámetros iniciales de la animación (duración y rango de desplazamiento)
    // una vez que el estado ha sido inicializado y el contexto está disponible.
    _updateAnimationParameters();

    // Inicia la animación en modo de repetición, haciendo que el texto se desplace
    // continuamente de derecha a izquierda.
    _controller.repeat();
  }

  /// Actualiza la duración de la animación y el rango del [Tween]
  /// basándose en el ancho real del texto y la velocidad actual.
  /// Esto es crucial para asegurar que todo el texto se muestre y que
  /// la velocidad de desplazamiento sea consistente y ajustable.
  void _updateAnimationParameters() {
    // Obtiene el ancho de la pantalla actual para cálculos relativos.
    final screenWidth = MediaQuery.of(context).size.width;
    // Se añade un espacio al principio y al final del contenido para un efecto
    // de desplazamiento más suave, evitando que el texto aparezca/desaparezca bruscamente.
    final fullText = ' ${widget.note.content} ';
    // Calcula el ancho que ocupa el texto completo con el tamaño de fuente actual.
    final currentTextWidth = _calculateTextWidth(fullText, _fontSize);

    // Calcula el valor final para el [Tween] de la animación.
    // La animación debe ir desde que el texto está completamente fuera de la pantalla a la derecha
    // hasta que el texto está completamente fuera de la pantalla a la izquierda.
    // [begin]: 1.0 significa que el borde izquierdo del texto está justo en el borde derecho de la pantalla (listo para entrar).
    // [end]: Un valor negativo que representa cuándo el borde derecho del texto ha desaparecido
    // completamente por el borde izquierdo de la pantalla, más un pequeño buffer (0.1)
    // para asegurar que no se corte al final.
    final double animationEnd = -((currentTextWidth / screenWidth) + 0.1);

    // Recalcula la duración de la animación para mantener una velocidad de lectura consistente.
    // La distancia total de desplazamiento para el punto de referencia del texto es:
    // screenWidth * (1.0 - animationEnd).
    const double basePixelsPerSecond =
        100.0; // Velocidad base de desplazamiento en píxeles por segundo.

    final double totalPixelsToScroll = screenWidth * (1.0 - animationEnd);
    final int newDurationSeconds =
        (totalPixelsToScroll / (basePixelsPerSecond * _speed))
            .round()
            .clamp(5, 120); // Limita la duración entre 5 y 120 segundos.

    // Actualiza la duración del controlador de animación con el nuevo valor calculado.
    _controller.duration = Duration(seconds: newDurationSeconds);

    // Crea un nuevo [Tween] para la animación, ya que los [Tween] son inmutables.
    // Esto redefine el rango de valores que la animación producirá.
    _animation = Tween<double>(
      begin: 1.0,
      end: animationEnd,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));

    // Si la animación estaba reproduciéndose ([_isPlaying] es true), se reinicia
    // para aplicar los nuevos parámetros de duración y rango. Si estaba pausada,
    // se mantiene detenida pero con los nuevos parámetros aplicados, lista para reanudar.
    if (_isPlaying) {
      _controller.reset();
      _controller.repeat();
    } else {
      _controller.stop(); // Si está pausado, lo mantiene detenido
    }
  }

  @override
  void dispose() {
    // Libera los recursos del controlador de animación para evitar fugas de memoria.
    _controller.dispose();
    // Restaura las orientaciones de pantalla preferidas a todas las posibles,
    // devolviendo el control al sistema operativo.
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  /// Alterna el estado de reproducción (play/pause) de la animación.
  /// Cuando se invoca, cambia el estado [_isPlaying] y reinicia o detiene
  /// el controlador de animación según corresponda.
  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _controller.repeat(); // Reanuda la animación.
      } else {
        _controller.stop(); // Pausa la animación.
      }
    });
  }

  /// Ajusta el tamaño de la fuente en respuesta a un gesto de arrastre vertical.
  /// Deslizar hacia arriba aumenta el tamaño de la letra, hacia abajo la disminuye.
  /// El tamaño se limita entre [_minFontSize] y [_maxFontSize].
  void _onVerticalDragUpdate(DragUpdateDetails details) {
    setState(() {
      _fontSize = (_fontSize - details.delta.dy).clamp(
        _minFontSize,
        _maxFontSize,
      );
      // Recalcula los parámetros de animación con el nuevo tamaño de fuente
      // para ajustar el rango de desplazamiento y la duración.
      _updateAnimationParameters();
    });
  }

  /// Establece la velocidad de desplazamiento de la animación.
  /// [speed] puede ser 1 (lento), 2 (normal) o 3 (rápido).
  /// Después de cambiar la velocidad, se actualizan los parámetros de la animación.
  void _setSpeed(int speed) {
    setState(() {
      _speed = speed;
      // Recalcula los parámetros de animación con la nueva velocidad
      // para ajustar la duración.
      _updateAnimationParameters();
    });
  }

  /// Construye un botón visual para seleccionar la velocidad de reproducción.
  /// Cada botón muestra un emoji distintivo para indicar la velocidad:
  /// 🐢 (lento), 🏃 (normal), 🚀 (rápido).
  Widget _buildSpeedButton(int speed) {
    // Verifica si esta velocidad está seleccionada actualmente.
    final isSelected = _speed == speed;
    final String speedEmoji;
    switch (speed) {
      case 1:
        speedEmoji = '🐢'; // Tortuga para velocidad lenta
        break;
      case 2:
        speedEmoji = '🏃'; // Corredor para velocidad normal
        break;
      case 3:
        speedEmoji = '🚀'; // Cohete para velocidad rápida
        break;
      default:
        speedEmoji = '${speed}x';
    }
    return GestureDetector(
      onTap: () => _setSpeed(speed), // Al tocar, se cambia la velocidad.
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.blue
              : Colors.white24, // Color de fondo según si está seleccionado o no.
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.white38,
            width: 1,
          ),
        ),
        child: Text(
          speedEmoji,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Obtiene las dimensiones de la pantalla para el posicionamiento de los widgets.
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Se añade un espacio al inicio y al final del contenido para que el texto
    // no aparezca y desaparezca bruscamente de los bordes de la pantalla.
    final fullText = ' ${widget.note.content} ';

    return Scaffold(
      backgroundColor: Colors.black, // Establece el fondo de la pantalla en negro.
      body: GestureDetector(
        onTap: _togglePlayPause, // Permite pausar/reanudar la reproducción tocando la pantalla.
        onVerticalDragUpdate: _onVerticalDragUpdate, // Permite cambiar el tamaño de la letra deslizando verticalmente.
        child: Stack(
          children: [
            // Contenedor de fondo negro que ocupa toda la pantalla.
            Container(color: Colors.black),

            // Widget que gestiona el desplazamiento horizontal del texto de la nota.
            Center(
              child: SizedBox(
                height: screenHeight,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _animation, // Escucha los cambios de [_animation].
                  builder: (context, child) {
                    return Stack(
                      children: [
                        Positioned(
                          // La posición horizontal del texto se controla mediante el valor de la animación.
                          left: screenWidth * _animation.value,
                          top: 0,
                          bottom: 0,
                          child: Center(
                            child: Text(
                              fullText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white, // Color del texto blanco.
                                fontSize: _fontSize, // Tamaño de fuente dinámico.
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                                letterSpacing: 1,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // Indicador de estado (PLAY/PAUSE) en la esquina superior derecha.
            // Cambia de color y texto según si la animación está activa o pausada.
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _isPlaying ? Colors.green : Colors.red, // Verde para PLAY, Rojo para PAUSE.
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _isPlaying ? 'PLAY' : 'PAUSE',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Indicador del tamaño de la letra actual en la esquina inferior derecha.
            Positioned(
              bottom: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Letra: ${_fontSize.toInt()}',
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
              ),
            ),

            // Botones de velocidad (1x, 2x, 3x) centrados en la parte inferior de la pantalla.
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSpeedButton(1), // Botón para velocidad 1x (tortuga).
                    const SizedBox(width: 8),
                    _buildSpeedButton(2), // Botón para velocidad 2x (corredor).
                    const SizedBox(width: 8),
                    _buildSpeedButton(3), // Botón para velocidad 3x (cohete).
                  ],
                ),
              ),
            ),

            // Instrucciones de uso para cambiar el tamaño de la fuente, en la esquina inferior izquierda.
            Positioned(
              bottom: 10,
              left: 10,
              child: Text(
                'Desliza ↑↓ para cambiar tamaño',
                style: const TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ),

            // Botón para cerrar la pantalla de reproducción, en la esquina superior izquierda.
            Positioned(
              top: 10,
              left: 10,
              child: IconButton(
                onPressed: () {
                  _controller.stop(); // Detiene la animación antes de salir.
                  Navigator.pop(context); // Cierra la pantalla y regresa a la anterior.
                },
                icon: const Icon(Icons.close, color: Colors.white54, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
