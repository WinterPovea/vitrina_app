import '../../../../core/state/base_view_model.dart';
import '../../../specialists/domain/entities/specialist.dart';
import '../../../specialists/domain/repositories/specialist_repository.dart';

/// Especialistas que ofrecen un servicio determinado.
class ServiceSpecialistsViewModel extends BaseViewModel {
  ServiceSpecialistsViewModel(this._repository);

  final SpecialistRepository _repository;

  List<Specialist> _specialists = const [];

  List<Specialist> get specialists => _specialists;

  Future<void> load(String serviceId) async {
    setLoading();
    try {
      _specialists = await _repository.getSpecialistsByService(serviceId);
      setLoaded(isEmpty: _specialists.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }
}
