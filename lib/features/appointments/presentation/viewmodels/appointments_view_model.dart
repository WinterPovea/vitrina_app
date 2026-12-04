import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointment_repository.dart';

class AppointmentsViewModel extends BaseViewModel {
  AppointmentsViewModel(
    this._repository, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AppointmentRepository _repository;
  final DateTime Function() _now;

  List<Appointment> _appointments = const [];
  String? _cancelingId;
  String? _actionError;

  List<Appointment> get appointments => _appointments;
  String? get cancelingId => _cancelingId;
  String? get actionError => _actionError;

  /// Turnos activos (`pending` o `confirmed`) cuyo `endAt` es posterior a `now()`,
  /// ordenados por `startAt` ascendente (el más próximo primero).
  List<Appointment> get upcoming {
    final current = _now();
    final list = _appointments
        .where((a) => a.isActive && a.endAt.isAfter(current))
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    return list;
  }

  /// Historial: turnos pasados, completados o cancelados, ordenados por `startAt` descendente.
  List<Appointment> get history {
    final current = _now();
    final list = _appointments
        .where((a) => !a.isActive || !a.endAt.isAfter(current))
        .toList()
      ..sort((a, b) => b.startAt.compareTo(a.startAt));
    return list;
  }

  /// Solo se permite cancelar turnos activos futuros (`startAt > now()`).
  bool canCancel(Appointment appointment) =>
      appointment.isActive && appointment.startAt.isAfter(_now());

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  Future<void> load() async {
    setLoading();
    _actionError = null;
    try {
      final fetched = await _repository.getMyAppointments();
      _appointments = fetched;
      setLoaded(isEmpty: _appointments.isEmpty);
    } catch (e) {
      _appointments = const [];
      setFailed(e);
    }
  }

  /// Cancela el turno en el servidor, recarga la lista y verifica que el estado
  /// quedó en `cancelled` (PostgREST responde con 0 filas y sin excepción si el RLS lo rechaza).
  Future<bool> cancel(String id) async {
    if (_cancelingId != null) return false;

    _cancelingId = id;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.cancel(id);
      final refreshed = await _repository.getMyAppointments();
      _appointments = refreshed;
      setLoaded(isEmpty: _appointments.isEmpty);

      Appointment? target;
      for (final item in refreshed) {
        if (item.id == id) {
          target = item;
          break;
        }
      }

      if (target == null || target.status != AppointmentStatus.cancelled) {
        _actionError = 'No se pudo cancelar el turno.';
        return false;
      }

      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _cancelingId = null;
      notifyListeners();
    }
  }
}
