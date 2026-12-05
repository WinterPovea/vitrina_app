import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/staff_profile.dart';
import '../../domain/repositories/staff_repository.dart';

class StaffProfileViewModel extends BaseViewModel {
  StaffProfileViewModel(this._repository);

  final StaffRepository _repository;

  StaffProfile? _specialist;
  bool _isSaving = false;
  String? _saveError;

  StaffProfile? get specialist => _specialist;
  bool get isSaving => _isSaving;
  String? get saveError => _saveError;

  Future<void> load() async {
    setLoading();
    _saveError = null;
    try {
      final spec = await _repository.getMySpecialist();
      _specialist = spec;
      setLoaded(isEmpty: false);
    } catch (e) {
      _specialist = null;
      setFailed(e);
    }
  }

  Future<bool> save({
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  }) async {
    final spec = _specialist;
    if (spec == null || _isSaving) return false;

    if (displayName.trim().isEmpty) {
      _saveError = 'El nombre visible es obligatorio.';
      notifyListeners();
      return false;
    }

    if (yearsExperience != null && yearsExperience < 0) {
      _saveError = 'Los años de experiencia deben ser 0 o mayor.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final updated = await _repository.updateMyProfile(
        specialistId: spec.id,
        displayName: displayName.trim(),
        title: title,
        bio: bio,
        avatarUrl: avatarUrl,
        phone: phone,
        whatsapp: whatsapp,
        yearsExperience: yearsExperience,
      );
      _specialist = updated;
      return true;
    } catch (e) {
      _saveError = AppException.from(e).message;
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
