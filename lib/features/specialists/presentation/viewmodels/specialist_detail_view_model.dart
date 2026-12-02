import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/specialist.dart';
import '../../domain/repositories/specialist_repository.dart';

/// Estado de la cabecera del perfil de un especialista (`specialist_overview`).
class SpecialistDetailViewModel extends BaseViewModel {
  SpecialistDetailViewModel(
    this._repository, {
    required this.specialistId,
  });

  final SpecialistRepository _repository;
  final String specialistId;

  Specialist? _specialist;

  Specialist? get specialist => _specialist;

  Future<void> load() async {
    setLoading();
    try {
      _specialist = await _repository.getSpecialist(specialistId);
      setLoaded(isEmpty: false);
    } catch (e) {
      _specialist = null;
      setFailed(e);
    }
  }
}
