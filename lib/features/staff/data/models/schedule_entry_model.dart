import '../../domain/entities/schedule_entry.dart';

class ScheduleEntryModel extends ScheduleEntry {
  ScheduleEntryModel.fromJson(Map<String, dynamic> json)
      : super(
          id: json['id'] as String,
          specialistId: json['specialist_id'] as String,
          weekday: (json['weekday'] as num).toInt(),
          startTime: ScheduleEntry.normalizeHhMm(json['start_time'] as String),
          endTime: ScheduleEntry.normalizeHhMm(json['end_time'] as String),
        );
}
