import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/staff_appointment.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';

class StaffAgendaViewModel extends BaseViewModel {
  StaffAgendaViewModel(
    this._repository, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final StaffRepository _repository;
  final DateTime Function() _now;

  StaffProfile? _specialist;
  List<StaffAppointment> _appointments = const [];
  String? _updatingId;
  String? _actionError;

  StaffProfile? get specialist => _specialist;
  List<StaffAppointment> get appointments => _appointments;
  String? get updatingId => _updatingId;
  String? get actionError => _actionError;

  DateTime get _todayStart {
    final n = _now().toLocal();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime get _tomorrowStart => _todayStart.add(const Duration(days: 1));

  /// Turnos activos (`pending` o `confirmed`) programados para hoy, orden ascendente.
  List<StaffAppointment> get today {
    final start = _todayStart;
    final end = _tomorrowStart;
    final list = _appointments.where((a) {
      final local = a.startAt.toLocal();
      return a.isActive && !local.isBefore(start) && local.isBefore(end);
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  /// Turnos activos a partir de mañana, orden ascendente.
  List<StaffAppointment> get upcoming {
    final tomorrow = _tomorrowStart;
    final list = _appointments
        .where((a) => a.isActive && !a.startAt.toLocal().isBefore(tomorrow))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  /// Turnos finalizados (`completed`/`cancelled`) o de días anteriores, orden descendente.
  List<StaffAppointment> get history {
    final start = _todayStart;
    final list = _appointments
        .where((a) => !a.isActive || a.startAt.toLocal().isBefore(start))
        .toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
    return list;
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
      final list = await _repository.getAgenda(spec.id);
      _specialist = spec;
      _appointments = list;
      setLoaded(isEmpty: _appointments.isEmpty);
    } catch (e) {
      _appointments = const [];
      setFailed(e);
    }
  }

  Future<bool> updateStatus(
    String appointmentId,
    AppointmentStatus newStatus,
  ) async {
    if (_updatingId != null) return false;

    _updatingId = appointmentId;
    _actionError = null;
    notifyListeners();

    try {
      final updated =
          await _repository.setAppointmentStatus(appointmentId, newStatus);
      _appointments = [
        for (final item in _appointments)
          if (item.id == appointmentId) updated else item,
      ];
      setLoaded(isEmpty: _appointments.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _updatingId = null;
      notifyListeners();
    }
  }
}
