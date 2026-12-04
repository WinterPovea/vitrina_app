import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/admin_specialist.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminSpecialistsViewModel extends BaseViewModel {
  AdminSpecialistsViewModel(this._repository);

  final AdminRepository _repository;

  List<AdminSpecialist> _specialists = const [];
  bool _isSubmitting = false;
  String? _togglingId;
  String? _actionError;

  List<AdminSpecialist> get specialists => _specialists;
  bool get isSubmitting => _isSubmitting;
  String? get togglingId => _togglingId;
  String? get actionError => _actionError;

  void clearActionError() {
    if (_actionError == null) return;
    _actionError = null;
    notifyListeners();
  }

  Future<void> load() async {
    setLoading();
    _actionError = null;
    try {
      final list = await _repository.getAllSpecialists();
      _specialists = list;
      setLoaded(isEmpty: _specialists.isEmpty);
    } catch (e) {
      _specialists = const [];
      setFailed(e);
    }
  }

  Future<bool> addSpecialist({
    required String email,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.addSpecialist(
        email: email,
        displayName: displayName,
        title: title,
        bio: bio,
        avatarUrl: avatarUrl,
        phone: phone,
        whatsapp: whatsapp,
        yearsExperience: yearsExperience,
      );
      final refreshed = await _repository.getAllSpecialists();
      _specialists = refreshed;
      setLoaded(isEmpty: _specialists.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateSpecialist({
    required String specialistId,
    required String displayName,
    String? title,
    String? bio,
    String? avatarUrl,
    String? phone,
    String? whatsapp,
    int? yearsExperience,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      final updated = await _repository.updateSpecialist(
        specialistId: specialistId,
        displayName: displayName,
        title: title,
        bio: bio,
        avatarUrl: avatarUrl,
        phone: phone,
        whatsapp: whatsapp,
        yearsExperience: yearsExperience,
      );
      _specialists = [
        for (final item in _specialists)
          if (item.id == specialistId) updated else item,
      ];
      setLoaded(isEmpty: _specialists.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> setActive(String specialistId, bool active) async {
    if (_togglingId != null) return false;

    _togglingId = specialistId;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.setSpecialistActive(specialistId, active);
      final refreshed = await _repository.getAllSpecialists();
      _specialists = refreshed;
      setLoaded(isEmpty: _specialists.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _togglingId = null;
      notifyListeners();
    }
  }
}
