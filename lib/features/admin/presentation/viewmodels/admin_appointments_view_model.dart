import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/admin_appointment.dart';
import '../../domain/entities/admin_specialist.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminAppointmentsViewModel extends BaseViewModel {
  AdminAppointmentsViewModel(this._repository);

  final AdminRepository _repository;

  List<AdminAppointment> _appointments = const [];
  List<AdminSpecialist> _specialists = const [];
  AppointmentStatus? _selectedStatus;
  String? _selectedSpecialistId;
  String? _updatingId;
  String? _actionError;

  List<AdminAppointment> get appointments => _appointments;
  List<AdminSpecialist> get specialists => _specialists;
  AppointmentStatus? get selectedStatus => _selectedStatus;
  String? get selectedSpecialistId => _selectedSpecialistId;
  String? get updatingId => _updatingId;
  String? get actionError => _actionError;

  List<AdminAppointment> get filtered {
    return _appointments.where((a) {
      if (_selectedStatus != null && a.status != _selectedStatus) return false;
      if (_selectedSpecialistId != null &&
          a.specialistId != _selectedSpecialistId) {
        return false;
      }
      return true;
    }).toList();
  }

  void setStatusFilter(AppointmentStatus? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    notifyListeners();
  }

  void setSpecialistFilter(String? specialistId) {
    if (_selectedSpecialistId == specialistId) return;
    _selectedSpecialistId = specialistId;
    notifyListeners();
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
      final results = await Future.wait([
        _repository.getAllAppointments(),
        _repository.getAllSpecialists(),
      ]);
      _appointments = results[0] as List<AdminAppointment>;
      _specialists = results[1] as List<AdminSpecialist>;
      setLoaded(isEmpty: _appointments.isEmpty);
    } catch (e) {
      _appointments = const [];
      _specialists = const [];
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
