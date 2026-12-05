import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../../services/domain/entities/service.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../domain/entities/offered_service.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';

class StaffServiceItem {
  const StaffServiceItem({
    required this.service,
    required this.isOffered,
    this.priceOverride,
  });

  final Service service;
  final bool isOffered;
  final double? priceOverride;

  double get effectivePrice => priceOverride ?? service.price;
}

class StaffServicesViewModel extends BaseViewModel {
  StaffServicesViewModel(this._staffRepository, this._serviceRepository);

  final StaffRepository _staffRepository;
  final ServiceRepository _serviceRepository;

  StaffProfile? _specialist;
  List<Service> _catalog = const [];
  final Map<String, double?> _offeredPrices = {};
  String? _busyServiceId;
  String? _actionError;

  StaffProfile? get specialist => _specialist;
  String? get busyServiceId => _busyServiceId;
  String? get actionError => _actionError;

  List<StaffServiceItem> get items => [
        for (final svc in _catalog)
          StaffServiceItem(
            service: svc,
            isOffered: _offeredPrices.containsKey(svc.id),
            priceOverride: _offeredPrices[svc.id],
          ),
      ];

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  Future<void> load() async {
    setLoading();
    _actionError = null;
    try {
      final spec = await _staffRepository.getMySpecialist();
      final results = await Future.wait([
        _serviceRepository.getServices(),
        _staffRepository.getOfferedServices(spec.id),
      ]);

      final catalog = results[0] as List<Service>;
      final offered = results[1] as List<OfferedService>;

      _specialist = spec;
      _catalog = catalog;
      _offeredPrices
        ..clear()
        ..addEntries(
          offered.map((o) => MapEntry(o.serviceId, o.priceOverride)),
        );

      setLoaded(isEmpty: _catalog.isEmpty);
    } catch (e) {
      _catalog = const [];
      _offeredPrices.clear();
      setFailed(e);
    }
  }

  Future<bool> toggleOffered(String serviceId, bool offered) async {
    final spec = _specialist;
    if (spec == null || _busyServiceId != null) return false;

    _busyServiceId = serviceId;
    _actionError = null;
    notifyListeners();

    try {
      if (offered) {
        await _staffRepository.addOfferedService(
          specialistId: spec.id,
          serviceId: serviceId,
        );
        _offeredPrices[serviceId] = null;
      } else {
        await _staffRepository.removeOfferedService(
          specialistId: spec.id,
          serviceId: serviceId,
        );
        _offeredPrices.remove(serviceId);
      }
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _busyServiceId = null;
      notifyListeners();
    }
  }

  Future<bool> savePriceOverride(String serviceId, double? priceOverride) async {
    final spec = _specialist;
    if (spec == null || _busyServiceId != null) return false;

    if (priceOverride != null && priceOverride < 0) {
      _actionError = 'El precio propio debe ser mayor o igual a 0.';
      notifyListeners();
      return false;
    }

    _busyServiceId = serviceId;
    _actionError = null;
    notifyListeners();

    try {
      await _staffRepository.updateOfferedPrice(
        specialistId: spec.id,
        serviceId: serviceId,
        priceOverride: priceOverride,
      );
      _offeredPrices[serviceId] = priceOverride;
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _busyServiceId = null;
      notifyListeners();
    }
  }
}
