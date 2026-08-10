import 'live_note_detector.dart';
import '../models/detected_item.dart';
import '../models/live_note_result.dart';
import '../models/shopping_result.dart';

/// Detector de listas de compras.
///
/// Detecta líneas con formato simple:
/// - `Pan 1.20`
/// - `Leche \$2.50`
/// - `Huevos USD 4.00`
///
/// Ignora líneas sin precio:
/// - `Hola mundo`
/// - `Comprar leche`
///
/// ## Filtro de direcciones
///
/// También ignora líneas que contienen palabras comunes de direcciones:
/// - `Mz 17 Villa 4`  → contiene "villa" y "mz"
/// - `Calle 13 No 45` → contiene "calle" y "no"
/// - `Av 6 Mz 2`      → contiene "av" y "mz"
///
/// ## Filtro rápido ([shouldRun])
///
/// Retorna `true` únicamente si el texto contiene al menos un dígito.
/// Esto evita analizar textos que claramente no tienen precios.
class ShoppingDetector implements LiveNoteDetector {
  const ShoppingDetector();

  static const _knownCurrencies = {'\$', 'USD', 'EUR', 'GBP', 'MX', 'COP'};

  /// Palabras comunes en direcciones que NO deben interpretarse como compras.
  /// Al detectar estas palabras en una línea, se asume que es una dirección
  /// y se omite el análisis de compras para esa línea.
  static const _addressKeywords = {
    'mz', 'villa', 'calle', 'casa', 'lote', 'no', 'nro',
    'av', 'avenida', 'col', 'colonia', 'fracc', 'priv',
    'depto', 'edif', 'km', 'esq', 'int', 'piso',
    'departamento', 'edificio', 'manzana', 'residencial',
    'condominio', 'conjunto', 'unidad',
  };

  @override
  bool shouldRun(String text) {
    // Verificar rápidamente si el texto contiene al menos un dígito.
    // No es necesario parsear completamente — solo decidir si ejecutar detect().
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    for (var i = 0; i < trimmed.length; i++) {
      if (_isDigit(trimmed.codeUnitAt(i))) return true;
    }
    return false;
  }

  static bool _isDigit(int codeUnit) => codeUnit >= 48 && codeUnit <= 57;

  /// Verifica si una línea parece una dirección (contiene palabras clave).
  /// Esto evita falsos positivos como "Mz 17 Villa 4" detectado como compra.
  static bool _looksLikeAddress(String line) {
    final lower = line.toLowerCase();
    for (final keyword in _addressKeywords) {
      if (lower.contains(keyword)) return true;
    }
    return false;
  }

  @override
  LiveNoteResult? detect(String text) {
    if (text.trim().isEmpty) return null;

    final items = <DetectedItem>[];
    final currencyCount = <String, int>{};

    final lines = text.split('\n');

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      // Ignorar líneas que parecen direcciones
      if (_looksLikeAddress(line)) continue;

      final parsed = _parseLine(line);
      if (parsed == null) continue;

      items.add(parsed.item);
      if (parsed.currency.isNotEmpty) {
        currencyCount[parsed.currency] =
            (currencyCount[parsed.currency] ?? 0) + 1;
      }
    }

    if (items.isEmpty) return null;

    // Determinar la moneda más usada
    String detectedCurrency = '';
    int maxCount = 0;
    currencyCount.forEach((currency, count) {
      if (count > maxCount) {
        maxCount = count;
        detectedCurrency = currency;
      }
    });

    final total = items.fold<double>(0, (sum, item) => sum + item.value);

    return LiveNoteResult(
      type: LiveNoteType.shopping,
      title: 'Compras detectadas',
      subtitle: '${items.length} ${items.length == 1 ? 'producto' : 'productos'}',
      icon: 0xe9cc, // Icons.shopping_bag_outlined
      priority: 10,
      data: ShoppingResult(
        items: items,
        total: total,
        currency: detectedCurrency,
      ),
    );
  }

  /// Analiza una línea y extrae producto + precio si existe.
  ///
  /// Formatos aceptados:
  /// - `Producto 1.20`
  /// - `Producto \$2.50`
  /// - `Producto USD 4.00`
  ///
  /// Retorna `null` si la línea no contiene un precio válido.
  _LineParseResult? _parseLine(String line) {
    final parts = line.split(RegExp(r'\s+'));
    if (parts.isEmpty) return null;

    // Intentar detectar el precio al final de la línea
    String? currency;
    double? price;
    int priceStartIndex = -1;

    // Buscar de atrás hacia adelante para encontrar el precio
    for (int i = parts.length - 1; i >= 0; i--) {
      final token = parts[i];

      // Intentar parsear como número
      final parsedPrice = _parsePrice(token);
      if (parsedPrice != null) {
        price = parsedPrice;
        priceStartIndex = i;
        // Verificar si el token anterior es una moneda (ej: "USD 2")
        if (i > 0 && _knownCurrencies.contains(parts[i - 1])) {
          currency = parts[i - 1];
        }
        break;
      }

      // Si el token es una moneda conocida, guardarla y seguir buscando
      if (_knownCurrencies.contains(token)) {
        currency = token;
        continue;
      }

      // Si encontramos un token que no es precio ni moneda, detener la búsqueda
      // (el precio debería estar al final)
      break;
    }

    if (price == null) return null;

    // Calcular dónde termina el nombre del producto
    int nameEnd;
    if (currency != null && currency.isNotEmpty) {
      // La moneda está antes del precio, así que el nombre termina antes de la moneda
      nameEnd = priceStartIndex - 1;
    } else {
      nameEnd = priceStartIndex;
    }

    if (nameEnd <= 0) return null; // No hay nombre de producto

    final name = parts.sublist(0, nameEnd).join(' ');
    if (name.isEmpty) return null;

    // Verificar que el nombre no sea solo una moneda sin producto
    if (_knownCurrencies.contains(name.trim())) return null;

    return _LineParseResult(
      item: DetectedItem(name: name, value: price, unit: currency ?? ''),
      currency: currency ?? '',
    );
  }

  /// Intenta parsear un token como número de precio.
  ///
  /// Acepta formatos como: "1.20", "2", "3.5", "0.99"
  /// Rechaza números sin parte decimal que sean muy grandes (precios realistas).
  double? _parsePrice(String token) {
    // Remover símbolos de moneda del token
    String clean = token;
    if (clean.startsWith('\$') || clean.startsWith('\u20ac') || clean.startsWith('\u00a3')) {
      clean = clean.substring(1);
    }
    if (clean.endsWith('\$') || clean.endsWith('\u20ac') || clean.endsWith('\u00a3')) {
      clean = clean.substring(0, clean.length - 1);
    }

    // Reemplazar coma por punto (formato europeo: 1,50 → 1.50)
    clean = clean.replaceAll(',', '.');

    final value = double.tryParse(clean);
    if (value == null) return null;

    // Precios razonables: entre 0.01 y 999999.99
    if (value <= 0 || value > 999999.99) return null;

    return value;
  }
}

class _LineParseResult {
  final DetectedItem item;
  final String currency;

  const _LineParseResult({required this.item, required this.currency});
}
