import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/category.dart';
import '../../domain/entities/service.dart';
import '../../domain/repositories/service_repository.dart';

/// Catálogo de servicios con filtro por categoría.
class ServiceListViewModel extends BaseViewModel {
  ServiceListViewModel(this._repository);

  final ServiceRepository _repository;

  List<Category> _categories = const [];
  List<Service> _services = const [];
  String? _selectedCategoryId;

  List<Category> get categories => _categories;
  List<Service> get services => _services;
  String? get selectedCategoryId => _selectedCategoryId;

  Future<void> load() async {
    setLoading();
    try {
      final results = await Future.wait([
        _repository.getCategories(),
        _repository.getServices(),
      ]);
      _categories = results[0] as List<Category>;
      _services = results[1] as List<Service>;
      setLoaded(isEmpty: _services.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }

  Future<void> selectCategory(String? id) async {
    _selectedCategoryId = id;
    setLoading();
    try {
      _services = await _repository.getServices(categoryId: id);
      setLoaded(isEmpty: _services.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }
}
