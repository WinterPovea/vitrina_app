/// Franja horaria semanal del especialista (`weekday`: 1 = lunes ... 7 = domingo).
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.specialistId,
    required this.weekday,
    required this.startTime,
    required this.endTime,
  });

  final String id;
  final String specialistId;
  final int weekday;

  /// Hora de inicio en formato `HH:mm`.
  final String startTime;

  /// Hora de fin en formato `HH:mm`.
  final String endTime;

  static const List<String> weekdayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static String weekdayLabel(int weekday) {
    if (weekday < 1 || weekday > 7) return 'Día $weekday';
    return weekdayNames[weekday - 1];
  }

  /// Normaliza `HH:mm:ss` → `HH:mm`.
  static String normalizeHhMm(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length >= 5) return trimmed.substring(0, 5);
    return trimmed;
  }

  /// Convierte `HH:mm` (o `HH:mm:ss`) a minutos desde 00:00, o `null` si es inválido.
  static int? parseMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }
}
