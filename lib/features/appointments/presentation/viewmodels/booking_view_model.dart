

import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../services/domain/entities/service.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointment_repository.dart';
import '../../domain/usecases/book_appointment_use_case.dart';

class BookingViewModel extends BaseViewModel {
  BookingViewModel({
    required ServiceRepository serviceRepository,
    required AppointmentRepository appointmentRepository,
    required BookAppointmentUseCase bookAppointmentUseCase,
    required this.specialistId,
    this.initialServiceId,
  })  : _serviceRepository = serviceRepository,
        _appointmentRepository = appointmentRepository,
        _bookAppointmentUseCase = bookAppointmentUseCase;

  final ServiceRepository _serviceRepository;
  final AppointmentRepository _appointmentRepository;
  final BookAppointmentUseCase _bookAppointmentUseCase;

  final String specialistId;
  final String? initialServiceId;

  static const int daysCount = 14;

  List<Service> _services = const [];
  Service? _selectedService;

  late final List<DateTime> _availableDates = _buildDates();
  late DateTime _selectedDate = _availableDates.first;

  ViewStatus _slotsStatus = ViewStatus.idle;
  AppException? _slotsError;
  List<TimeSlot> _slots = const [];
  TimeSlot? _selectedSlot;

  String _notes = '';
  bool _isSubmitting = false;
  int _slotsRequestId = 0;

  List<Service> get services => _services;
  Service? get selectedService => _selectedService;

  List<DateTime> get availableDates => _availableDates;
  DateTime get selectedDate => _selectedDate;

  ViewStatus get slotsStatus => _slotsStatus;
  AppException? get slotsError => _slotsError;
  String get slotsErrorMessage => _slotsError?.message ?? 'No se pudieron cargar los horarios.';
  bool get canRetrySlots => _slotsError?.isRetryable ?? true;
  List<TimeSlot> get slots => _slots;
  TimeSlot? get selectedSlot => _selectedSlot;

  String get notes => _notes;
  bool get isSubmitting => _isSubmitting;

  bool get canSubmit =>
      !_isSubmitting && _selectedService != null && _selectedSlot != null;

  static List<DateTime> _buildDates() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(daysCount, (i) => today.add(Duration(days: i)));
  }

  Future<void> loadInitial() async {
    setLoading();
    _selectedService = null;
    _selectedSlot = null;
    _slots = const [];
    _slotsStatus = ViewStatus.idle;
    _slotsError = null;

    try {
      final list = await _serviceRepository.getServicesBySpecialist(specialistId);
      _services = list;

      if (list.isEmpty) {
        setLoaded(isEmpty: true);
        return;
      }

      Service? preselected;
      if (initialServiceId != null && initialServiceId!.isNotEmpty) {
        for (final item in list) {
          if (item.id == initialServiceId) {
            preselected = item;
            break;
          }
        }
      }

      _selectedService = preselected;
      setLoaded(isEmpty: false);

      if (_selectedService != null) {
        await _loadSlots();
      }
    } catch (e) {
      _services = const [];
      setFailed(e);
    }
  }

  Future<void> selectService(Service service) async {
    final isSame = _selectedService?.id == service.id;
    _selectedService = service;
    _selectedSlot = null;
    if (!isSame) {
      notifyListeners();
    }
    await _loadSlots();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    _selectedDate = normalized;
    _selectedSlot = null;
    notifyListeners();
    await _loadSlots();
  }

  Future<void> retrySlots() => _loadSlots();

  void selectSlot(TimeSlot slot) {
    _selectedSlot = slot;
    notifyListeners();
  }

  void updateNotes(String value) {
    _notes = value;
  }

  Future<void> _loadSlots() async {
    final service = _selectedService;
    if (service == null) return;

    final requestId = ++_slotsRequestId;
    _slotsStatus = ViewStatus.loading;
    _slotsError = null;
    _slots = const [];
    _selectedSlot = null;
    notifyListeners();

    try {
      final fetched = await _appointmentRepository.getAvailableSlots(
        specialistId: specialistId,
        serviceId: service.id,
        date: _selectedDate,
      );
      if (requestId != _slotsRequestId) return;

      _slots = fetched;
      _slotsError = null;
      _slotsStatus = fetched.isEmpty ? ViewStatus.empty : ViewStatus.data;
      notifyListeners();
    } catch (e) {
      if (requestId != _slotsRequestId) return;
      _slots = const [];
      _slotsError = AppException.from(e);
      _slotsStatus = ViewStatus.error;
      notifyListeners();
    }
  }

  /// Devuelve `null` si la reserva se completó con éxito, o un mensaje de error
  /// si falló (incluyendo el conflicto `23P01` / `AppErrorType.conflict`).
  Future<String?> submitBooking() async {
    if (_isSubmitting) return null;

    final service = _selectedService;
    if (service == null) {
      return 'Elige un servicio para tu turno.';
    }

    _isSubmitting = true;
    notifyListeners();

    try {
      await _bookAppointmentUseCase.call(
        specialistId: specialistId,
        serviceId: service.id,
        slot: _selectedSlot,
        notes: _notes,
      );
      _isSubmitting = false;
      notifyListeners();
      return null;
    } catch (e) {
      final appError = AppException.from(e);
      _isSubmitting = false;

      if (appError.type == AppErrorType.conflict) {
        _selectedSlot = null;
        notifyListeners();
        await _loadSlots();
        return appError.message;
      }

      notifyListeners();
      return appError.message;
    }
  }
}