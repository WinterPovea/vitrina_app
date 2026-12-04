import '../../../../core/error/app_exception.dart';
import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/admin_category.dart';
import '../../domain/entities/admin_service.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminCatalogViewModel extends BaseViewModel {
  AdminCatalogViewModel(this._repository);

  final AdminRepository _repository;

  List<AdminService> _services = const [];
  List<AdminCategory> _categories = const [];
  bool _isSubmitting = false;
  String? _togglingServiceId;
  String? _actionError;

  List<AdminService> get services => _services;
  List<AdminCategory> get categories => _categories;
  bool get isSubmitting => _isSubmitting;
  String? get togglingServiceId => _togglingServiceId;
  String? get actionError => _actionError;

  String? categoryNameFor(String? categoryId) {
    if (categoryId == null) return null;
    for (final c in _categories) {
      if (c.id == categoryId) return c.name;
    }
    return null;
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
        _repository.getAllServices(),
        _repository.getAllCategories(),
      ]);
      _services = results[0] as List<AdminService>;
      _categories = results[1] as List<AdminCategory>;
      setLoaded(isEmpty: _services.isEmpty && _categories.isEmpty);
    } catch (e) {
      _services = const [];
      _categories = const [];
      setFailed(e);
    }
  }

  Future<bool> saveService({
    String? serviceId,
    required String name,
    required int durationMinutes,
    required double price,
    String? description,
    String? categoryId,
    String? imageUrl,
  }) async {
    if (_isSubmitting) return false;

    if (name.trim().isEmpty) {
      _actionError = 'El nombre del servicio es obligatorio.';
      notifyListeners();
      return false;
    }
    if (durationMinutes <= 0) {
      _actionError = 'La duración debe ser mayor a 0 minutos.';
      notifyListeners();
      return false;
    }
    if (price < 0) {
      _actionError = 'El precio debe ser mayor o igual a 0.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      if (serviceId == null) {
        await _repository.createService(
          name: name,
          durationMinutes: durationMinutes,
          price: price,
          description: description,
          categoryId: categoryId,
          imageUrl: imageUrl,
        );
      } else {
        await _repository.updateService(
          serviceId: serviceId,
          name: name,
          durationMinutes: durationMinutes,
          price: price,
          description: description,
          categoryId: categoryId,
          imageUrl: imageUrl,
        );
      }
      _services = await _repository.getAllServices();
      setLoaded(isEmpty: _services.isEmpty && _categories.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> setServiceActive(String serviceId, bool active) async {
    if (_togglingServiceId != null) return false;

    _togglingServiceId = serviceId;
    _actionError = null;
    notifyListeners();

    try {
      await _repository.setServiceActive(serviceId, active);
      _services = await _repository.getAllServices();
      setLoaded(isEmpty: _services.isEmpty && _categories.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _togglingServiceId = null;
      notifyListeners();
    }
  }

  Future<bool> saveCategory({
    String? categoryId,
    required String name,
    required int sortOrder,
  }) async {
    if (_isSubmitting) return false;

    if (name.trim().isEmpty) {
      _actionError = 'El nombre de la categoría es obligatorio.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      if (categoryId == null) {
        await _repository.createCategory(name: name, sortOrder: sortOrder);
      } else {
        await _repository.updateCategory(
          categoryId: categoryId,
          name: name,
          sortOrder: sortOrder,
        );
      }
      _categories = await _repository.getAllCategories();
      setLoaded(isEmpty: _services.isEmpty && _categories.isEmpty);
      return true;
    } catch (e) {
      _actionError = AppException.from(e).message;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
