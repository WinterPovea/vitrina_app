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
    String? preselectedServiceId,
    String? initialServiceId,
    DateTime Function()? now,
  })  : _serviceRepository = serviceRepository,
        _appointmentRepository = appointmentRepository,
        _bookAppointmentUseCase = bookAppointmentUseCase,
        preselectedServiceId = preselectedServiceId ?? initialServiceId,
        _now = now ?? DateTime.now;

  final ServiceRepository _serviceRepository;
  final AppointmentRepository _appointmentRepository;
  final BookAppointmentUseCase _bookAppointmentUseCase;
  final DateTime Function() _now;

  final String specialistId;
  final String? preselectedServiceId;

  static const int daysCount = 14;

  List<Service> _services = const [];
  Service? _selectedService;

  late final List<DateTime> _days = _buildDates(_now());
  late DateTime _selectedDate = _days.first;

  ViewStatus _slotsStatus = ViewStatus.idle;
  AppException? _slotsError;
  List<TimeSlot> _slots = const [];
  TimeSlot? _selectedSlot;

  String _notes = '';
  bool _isSubmitting = false;
  AppException? _submitError;
  int _slotsRequestId = 0;

  List<Service> get services => _services;
  Service? get selectedService => _selectedService;

  List<DateTime> get days => _days;
  List<DateTime> get availableDates => _days;
  DateTime get selectedDate => _selectedDate;

  ViewStatus get slotsStatus => _slotsStatus;
  AppException? get slotsError => _slotsError;
  String get slotsErrorMessage =>
      _slotsError?.message ?? 'No se pudieron cargar los horarios.';
  bool get canRetrySlots => _slotsError?.isRetryable ?? true;
  List<TimeSlot> get slots => _slots;
  TimeSlot? get selectedSlot => _selectedSlot;

  String get notes => _notes;
  bool get isSubmitting => _isSubmitting;
  AppException? get submitError => _submitError;

  bool get canSubmit =>
      !_isSubmitting && _selectedService != null && _selectedSlot != null;

  static List<DateTime> _buildDates(DateTime reference) {
    final today = DateTime(reference.year, reference.month, reference.day);
    return List.generate(daysCount, (i) => today.add(Duration(days: i)));
  }

  Future<void> load() async {
    setLoading();
    _selectedService = null;
    _selectedSlot = null;
    _slots = const [];
    _slotsStatus = ViewStatus.idle;
    _slotsError = null;
    _submitError = null;

    try {
      final list = await _serviceRepository.getServicesBySpecialist(specialistId);
      _services = list;

      if (list.isEmpty) {
        setLoaded(isEmpty: true);
        return;
      }

      Service? preselected;
      if (preselectedServiceId != null && preselectedServiceId!.isNotEmpty) {
        for (final item in list) {
          if (item.id == preselectedServiceId) {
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

  Future<void> loadInitial() => load();

  Future<void> selectService(Service service) async {
    final isSame = _selectedService?.id == service.id;
    _selectedService = service;
    _selectedSlot = null;
    _submitError = null;
    if (!isSame) {
      notifyListeners();
    }
    await _loadSlots();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    _selectedDate = normalized;
    _selectedSlot = null;
    _submitError = null;
    notifyListeners();
    await _loadSlots();
  }

  Future<void> retrySlots() => _loadSlots();

  void selectSlot(TimeSlot? slot) {
    _selectedSlot = slot;
    _submitError = null;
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

  /// Confirma la reserva delegando reglas de negocio en [BookAppointmentUseCase].
  /// Devuelve el [Appointment] creado o `null` si ocurre un error (expuesto en [submitError]).
  Future<Appointment?> confirm({String? notes}) async {
    if (_isSubmitting) return null;

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    var reloadAfterConflict = false;

    try {
      final service = _selectedService;
      if (service == null) {
        throw const AppException(
          AppErrorType.validation,
          'Elige un servicio para tu turno.',
        );
      }

      final created = await _bookAppointmentUseCase.call(
        specialistId: specialistId,
        serviceId: service.id,
        slot: _selectedSlot,
        notes: notes ?? _notes,
        now: _now(),
      );
      return created;
    } catch (e) {
      final appError = AppException.from(e);
      _submitError = appError;

      if (appError.type == AppErrorType.conflict) {
        _selectedSlot = null;
        reloadAfterConflict = true;
      }
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
      if (reloadAfterConflict) {
        await _loadSlots();
      }
    }
  }
}
