import '../../../../core/state/base_view_model.dart';
import '../../../services/domain/entities/service.dart';
import '../../../services/domain/repositories/service_repository.dart';

/// Estado de los servicios que ofrece un especialista (relación `specialist_services`).
/// Permite seleccionar a lo sumo un servicio para pasarlo como `serviceId` a la reserva.
class SpecialistServicesViewModel extends BaseViewModel {
  SpecialistServicesViewModel(
    this._repository, {
    required this.specialistId,
  });

  final ServiceRepository _repository;
  final String specialistId;

  List<Service> _services = const [];
  String? _selectedServiceId;

  List<Service> get services => _services;
  String? get selectedServiceId => _selectedServiceId;

  Service? get selected {
    if (_selectedServiceId == null) return null;
    for (final service in _services) {
      if (service.id == _selectedServiceId) return service;
    }
    return null;
  }

  /// Selecciona un servicio; tocar de nuevo el mismo lo deselecciona.
  void select(String id) {
    _selectedServiceId = _selectedServiceId == id ? null : id;
    notifyListeners();
  }

  Future<void> load() async {
    setLoading();
    try {
      _services = await _repository.getServicesBySpecialist(specialistId);
      if (_selectedServiceId != null && !_services.any((s) => s.id == _selectedServiceId)) {
        _selectedServiceId = null;
      }
      setLoaded(isEmpty: _services.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }
}
