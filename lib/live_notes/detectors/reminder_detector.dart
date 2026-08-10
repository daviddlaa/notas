import 'live_note_detector.dart';
import '../models/live_note_result.dart';
import '../models/reminder_result.dart';

/// Detector de fechas y recordatorios.
///
/// Detecta:
/// - Palabras clave: "mañana", "hoy", "pasado mañana", "próximo"
/// - Fechas ISO: "2026-07-29", "29/07/2026", "29-07-2026"
/// - Días de semana: "lunes", "martes", etc.
/// - Formato: "evento el fecha" o "fecha: evento"
class ReminderDetector implements LiveNoteDetector {
  const ReminderDetector();

  static const _keywords = {
    'mañana', 'hoy', 'pasado', 'próximo', 'proximo', 'siguiente',
    'recordar', 'recordatorio', 'evento', 'cita', 'reunión', 'reunion',
    'cumpleaños', 'cumple', 'entrega', 'vencimiento', 'deadline',
  };

  static const _weekDays = {
    'lunes', 'martes', 'miércoles', 'miercoles', 'jueves',
    'viernes', 'sábado', 'sabado', 'domingo',
  };

  static const _months = {
    'enero': 1, 'febrero': 2, 'marzo': 3, 'abril': 4,
    'mayo': 5, 'junio': 6, 'julio': 7, 'agosto': 8,
    'septiembre': 9, 'octubre': 10, 'noviembre': 11, 'diciembre': 12,
    'ene': 1, 'feb': 2, 'mar': 3, 'abr': 4, 'may': 5, 'jun': 6,
    'jul': 7, 'ago': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dic': 12,
  };

  @override
  bool shouldRun(String text) {
    final lower = text.toLowerCase().trim();
    if (lower.isEmpty) return false;

    // Buscar palabras clave de fechas
    for (final keyword in _keywords) {
      if (lower.contains(keyword)) return true;
    }
    for (final day in _weekDays) {
      if (lower.contains(day)) return true;
    }
    for (final month in _months.keys) {
      if (lower.contains(month)) return true;
    }
    // Buscar patrones de fecha: dd/mm, dd-mm, yyyy-mm-dd
    if (RegExp(r'\d{1,4}[/-]\d{1,4}([/-]\d{2,4})?').hasMatch(lower)) return true;

    return false;
  }

  @override
  LiveNoteResult? detect(String text) {
    final lines = text.split('\n');
    final reminders = <ReminderItem>[];
    final now = DateTime.now();

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final reminder = _parseReminder(line, now);
      if (reminder != null) reminders.add(reminder);
    }

    if (reminders.isEmpty) return null;

    final count = reminders.length;

    return LiveNoteResult(
      type: LiveNoteType.reminder,
      title: count == 1
          ? reminders.first.formattedDate
          : 'Recordatorios',
      subtitle: count == 1
          ? reminders.first.description
          : '$count fechas detectadas',
      icon: 0xe7f4, // Icons.notifications_outlined
      priority: 15,
      data: ReminderResult(items: reminders),
    );
  }

  ReminderItem? _parseReminder(String line, DateTime now) {
    final lower = line.toLowerCase();

    // Detectar "mañana"
    if (lower.contains('mañana') && !lower.contains('pasado mañana')) {
      final tomorrow = now.add(const Duration(days: 1));
      final dateStr = '${tomorrow.day} ${_monthName(tomorrow.month)} ${tomorrow.year}';
      return ReminderItem(
        description: line,
        formattedDate: dateStr,
        originalText: 'mañana',
      );
    }

    // Detectar "pasado mañana"
    if (lower.contains('pasado mañana') || lower.contains('pasado manana')) {
      final dayAfter = now.add(const Duration(days: 2));
      final dateStr = '${dayAfter.day} ${_monthName(dayAfter.month)} ${dayAfter.year}';
      return ReminderItem(
        description: line,
        formattedDate: dateStr,
        originalText: 'pasado mañana',
      );
    }

    // Detectar "hoy"
    if (lower.contains('hoy')) {
      final dateStr = '${now.day} ${_monthName(now.month)} ${now.year}';
      return ReminderItem(
        description: line,
        formattedDate: dateStr,
        originalText: 'hoy',
      );
    }

    // Detectar fecha ISO: 2026-07-29 o 29/07/2026
    final dateMatch = RegExp(r'(\d{1,4})[/-](\d{1,2})(?:[/-](\d{2,4}))?').firstMatch(line);
    if (dateMatch != null) {
      final part1 = dateMatch.group(1)!;
      final part2 = dateMatch.group(2)!;
      final part3 = dateMatch.group(3);

      int year, month, day;
      if (part1.length == 4) {
        // Formato ISO: yyyy-mm-dd
        year = int.parse(part1);
        month = int.parse(part2);
        day = part3 != null ? int.parse(part3) : 1;
      } else if (part3 != null && part3.length == 4) {
        // Formato: dd/mm/yyyy
        day = int.parse(part1);
        month = int.parse(part2);
        year = int.parse(part3);
      } else {
        // dd/mm o dd-mm (sin año)
        day = int.parse(part1);
        month = int.parse(part2);
        year = now.year;
        // Ajustar si la fecha ya pasó este año
        final parsed = DateTime(year, month, day);
        if (parsed.isBefore(now.subtract(const Duration(days: 1)))) {
          year++;
        }
      }

      if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
        final dateStr = '$day ${_monthName(month)} $year';
        return ReminderItem(
          description: line.replaceAll(RegExp(r'\s+'), ' '),
          formattedDate: dateStr,
          originalText: dateMatch.group(0)!,
        );
      }
    }

    // Detectar meses: "15 de julio", "julio 15"
    for (final entry in _months.entries) {
      if (lower.contains(entry.key)) {
        final month = entry.value;
        // Buscar un día antes o después del mes
        final beforeMatch = RegExp(r'(\d{1,2})\s*de?\s*' + entry.key).firstMatch(lower);
        final afterMatch = RegExp(entry.key + r'\s+(\d{1,2})').firstMatch(lower);

        int day;
        String matched;
        if (beforeMatch != null) {
          day = int.parse(beforeMatch.group(1)!);
          matched = beforeMatch.group(0)!;
        } else if (afterMatch != null) {
          day = int.parse(afterMatch.group(1)!);
          matched = afterMatch.group(0)!;
        } else {
          continue;
        }

        int year = now.year;
        final parsed = DateTime(year, month, day);
        if (parsed.isBefore(now.subtract(const Duration(days: 1)))) {
          year++;
        }

        if (day >= 1 && day <= 31) {
          final dateStr = '$day ${_monthName(month)} $year';
          return ReminderItem(
            description: line.replaceAll(RegExp(r'\s+'), ' '),
            formattedDate: dateStr,
            originalText: matched,
          );
        }
      }
    }

    // Detectar días de semana
    for (final day in _weekDays) {
      if (lower.contains(day)) {
        final weekDay = _weekDayIndex(day);
        if (weekDay == null) continue;

        // Calcular próxima ocurrencia de ese día
        final currentWeekDay = now.weekday; // 1=lunes, 7=domingo
        int daysUntil = weekDay - currentWeekDay;
        if (daysUntil <= 0) daysUntil += 7; // Si ya pasó, próxima semana

        final nextDate = now.add(Duration(days: daysUntil));
        final dateStr = '${nextDate.day} ${_monthName(nextDate.month)} ${nextDate.year}';

        // Solo si la línea es principalmente sobre ese día
        final words = lower.split(RegExp(r'\s+'));
        if (words.any((w) => w == day || w.startsWith(day))) {
          return ReminderItem(
            description: line.replaceAll(RegExp(r'\s+'), ' '),
            formattedDate: dateStr,
            originalText: day,
          );
        }
      }
    }

    return null;
  }

  String _monthName(int month) {
    const names = ['', 'ene', 'feb', 'mar', 'abr', 'may', 'jun',
                   'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];
    return names[month];
  }

  int? _weekDayIndex(String day) {
    const map = {
      'lunes': 1, 'martes': 2, 'miércoles': 3, 'miercoles': 3,
      'jueves': 4, 'viernes': 5, 'sábado': 6, 'sabado': 6, 'domingo': 7,
    };
    return map[day];
  }
}
