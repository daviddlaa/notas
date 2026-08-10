// ignore_for_file: use_build_context_synchronously

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/note.dart';
import '../services/qr_utils.dart';
import '../services/storage_service.dart';

/// Pantalla de escáner QR.
/// Permite escanear un código QR generado desde otra nota y guardarla como nueva nota.
/// Valida duplicados mediante content_hash y registra el historial de importaciones.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage>
    with SingleTickerProviderStateMixin {
  late MobileScannerController _controller;
  bool _isProcessing = false;
  bool _hasError = false;
  String _errorMessage = '';
  late AnimationController _scanLineController;
  late Animation<double> _scanLineAnimation;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      torchEnabled: false,
      formats: const [BarcodeFormat.qrCode],
    );

    // Animación para la línea de escaneo
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _scanLineAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _scanLineController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scanLineController.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue == null || rawValue.isEmpty) continue;

      setState(() {
        _isProcessing = true;
      });

      // Intentar decodificar el QR como nota
      final noteData = QrUtils.decodeNote(rawValue);
      if (noteData == null) {
        setState(() {
          _hasError = true;
          _errorMessage = 'QR inválido o no es una nota compatible';
          _isProcessing = false;
        });
        return;
      }

      // Verificar si ya existe una nota con el mismo hash (evitar duplicados)
      final existingNote =
          await StorageService.findExistingByHash(noteData.contentHash);

      if (existingNote != null) {
        // Ya existe → mostrar opciones
        if (mounted) {
          _showDuplicateDialog(noteData, existingNote);
        }
        return;
      }

      // No existe → importar la nota
      await _importNote(noteData);
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  /// Importa la nota escaneada y registra la importación
  Future<void> _importNote(QrNoteData noteData) async {
    try {
      final savedNote = await StorageService.importNoteFromQr(
        title: noteData.title,
        content: noteData.content,
        contentHash: noteData.contentHash,
        sourceUserId: noteData.sourceUserId,
      );

      if (savedNote != null && mounted) {
        HapticFeedback.mediumImpact();
        // Devolvemos la nota creada para que HomePage navegue al visor
        Navigator.pop(context, savedNote);
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Error al guardar la nota';
        _isProcessing = false;
      });
    }
  }

  /// Muestra un diálogo cuando la nota ya existe
  void _showDuplicateDialog(QrNoteData noteData, Note existingNote) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(CupertinoIcons.exclamationmark_circle,
                color: Colors.orange.shade400),
            const SizedBox(width: 12),
            const Expanded(child: Text('Nota duplicada')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Esta nota ya existe en tu dispositivo:'),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                existingNote.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '¿Quieres importarla de todas formas?',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _isProcessing = false;
              });
            },
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              // Importar de todas formas (sin check de hash)
              _importNote(noteData);
            },
            child: Text(
              'Importar duplicado',
              style: TextStyle(color: Colors.orange.shade700),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleTorch() {
    _controller.toggleTorch();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Escanear QR'),
        centerTitle: true,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: _toggleTorch,
            tooltip: 'Linterna',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Cámara / Escáner
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            fit: BoxFit.cover,
            errorBuilder: (context, error, child) {
              return Container(
                color: Colors.black,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.camera_viewfinder,
                        size: 64,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Error al acceder a la cámara',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Asegúrate de haber concedido permisos de cámara',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Overlay con marco de escaneo
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Stack(
                children: [
                  // Esquinas decorativas
                  ..._buildCornerStrips(colorScheme),
                  // Línea de escaneo animada
                  AnimatedBuilder(
                    animation: _scanLineAnimation,
                    builder: (context, child) {
                      return Positioned(
                        top: 240 * _scanLineAnimation.value,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 2,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            boxShadow: [
                              BoxShadow(
                                color: colorScheme.primary.withValues(alpha: 0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Instrucciones
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'Apunta al código QR en la nota',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 15,
                ),
              ),
            ),
          ),

          // Indicador de procesamiento
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Procesando...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // Error
          if (_hasError)
            Positioned(
              top: 80,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade900.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(CupertinoIcons.exclamationmark_circle,
                        color: Colors.white),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(CupertinoIcons.xmark,
                          color: Colors.white, size: 16),
                      onPressed: () {
                        setState(() {
                          _hasError = false;
                          _isProcessing = false;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildCornerStrips(ColorScheme colorScheme) {
    return [
      Positioned(
        top: -1,
        left: -1,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colorScheme.primary, width: 4),
              left: BorderSide(color: colorScheme.primary, width: 4),
            ),
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(16)),
          ),
        ),
      ),
      Positioned(
        top: -1,
        right: -1,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: colorScheme.primary, width: 4),
              right: BorderSide(color: colorScheme.primary, width: 4),
            ),
            borderRadius: const BorderRadius.only(topRight: Radius.circular(16)),
          ),
        ),
      ),
      Positioned(
        bottom: -1,
        left: -1,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colorScheme.primary, width: 4),
              left: BorderSide(color: colorScheme.primary, width: 4),
            ),
            borderRadius:
                const BorderRadius.only(bottomLeft: Radius.circular(16)),
          ),
        ),
      ),
      Positioned(
        bottom: -1,
        right: -1,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colorScheme.primary, width: 4),
              right: BorderSide(color: colorScheme.primary, width: 4),
            ),
            borderRadius:
                const BorderRadius.only(bottomRight: Radius.circular(16)),
          ),
        ),
      ),
    ];
  }
}
