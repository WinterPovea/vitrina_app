import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/schedule_entry.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';

class StaffScheduleViewModel extends BaseViewModel {
  StaffScheduleViewModel(this._repository);

  final StaffRepository _repository;

  StaffProfile? _specialist;
  List<ScheduleEntry> _entries = const [];
  bool _isSaving = false;
  String? _deletingId;
  String? _actionError;

  StaffProfile? get specialist => _specialist;
  List<ScheduleEntry> get entries => _entries;
  bool get isSaving => _isSaving;
  String? get deletingId => _deletingId;
  String? get actionError => _actionError;

  /// Entradas agrupadas por día de la semana (`1..7`), ordenadas por hora inicio.
  Map<int, List<ScheduleEntry>> get entriesByWeekday {
    final map = <int, List<ScheduleEntry>>{};
    for (final entry in _entries) {
      map.putIfAbsent(entry.weekday, () => <ScheduleEntry>[]).add(entry);
    }
    for (final list in map.values) {
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
    }
    return map;
  }

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  Future<void> load() async {
    setLoading();
    _actionError = null;
    try {
      final spec = await _repository.getMySpecialist();
      final schedule = await _repository.getMySchedule(spec.id);
      _specialist = spec;
      _entries = schedule;
      setLoaded(isEmpty: _entries.isEmpty);
    } catch (e) {
      _entries = const [];
      setFailed(e);
    }
  }

  Future<bool> addEntry({
    required int weekday,
    required String startTime,
    required String endTime,
  }) async {
    final spec = _specialist;
    if (spec == null || _isSaving) return false;

    final startMins = ScheduleEntry.parseMinutes(startTime);
    final endMins = ScheduleEntry.parseMinutes(endTime);
    if (weekday < 1 || weekday > 7 || startMins == null || endMins == null) {
      _actionError = 'Selecciona un día y horario válidos.';
      notifyListeners();
      return false;
    }
    if (endMins <= startMins) {
      _actionError = 'La hora de fin debe ser posterior a la hora de inicio.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      final created = await _repository.addScheduleEntry(
        specialistId: spec.id,
        weekday: weekday,
        startTime: ScheduleEntry.normalizeHhMm(startTime),
        endTime: ScheduleEntry.normalizeHhMm(endTime),
      );
      _entries = [..._entries, created]
        ..sort((a, b) {
          final byDay = a.weekday.compareTo(b.weekday);
          return byDay != 0 ? byDay : a.startTime.compareTo(b.startTime);
        });
      setLoaded(isEmpty: _entries.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteEntry(String entryId) async {
    if (_deletingId != null) return false;

    _deletingId = entryId;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.deleteScheduleEntry(entryId);
      _entries = _entries.where((e) => e.id != entryId).toList();
      setLoaded(isEmpty: _entries.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _deletingId = null;
      notifyListeners();
    }
  }
}
