import '../../../../core/state/base_view_model.dart';
import '../../../organization/domain/entities/organization.dart';
import '../../../organization/domain/repositories/organization_repository.dart';
import '../../../services/domain/entities/category.dart';
import '../../../services/domain/entities/service.dart';
import '../../../services/domain/repositories/service_repository.dart';
import '../../../specialists/domain/entities/specialist.dart';
import '../../../specialists/domain/repositories/specialist_repository.dart';

/// ViewModel de la pantalla de inicio: carga organización, categorías,
/// servicios destacados (máx. 4) y especialistas destacados (máx. 5 por rating).
class HomeViewModel extends BaseViewModel {
  HomeViewModel(
    this._organizationRepository,
    this._serviceRepository,
    this._specialistRepository,
  );

  final OrganizationRepository _organizationRepository;
  final ServiceRepository _serviceRepository;
  final SpecialistRepository _specialistRepository;

  Organization? _organization;
  List<Category> _categories = const [];
  List<Service> _featuredServices = const [];
  List<Specialist> _topSpecialists = const [];

  Organization? get organization => _organization;
  List<Category> get categories => _categories;
  List<Service> get featuredServices => _featuredServices;
  List<Specialist> get topSpecialists => _topSpecialists;

  Future<void> load() async {
    setLoading();
    try {
      final results = await Future.wait([
        _organizationRepository.getCurrent(),
        _serviceRepository.getCategories(),
        _serviceRepository.getServices(),
        _specialistRepository.getSpecialists(),
      ]);

      final org = results[0] as Organization;
      final cats = results[1] as List<Category>;
      final services = results[2] as List<Service>;
      final specialists = List<Specialist>.from(results[3] as List<Specialist>)
        ..sort((a, b) => b.avgRating.compareTo(a.avgRating));

      _organization = org;
      _categories = cats;
      _featuredServices = services.take(4).toList();
      _topSpecialists = specialists.take(5).toList();

      setLoaded(isEmpty: _featuredServices.isEmpty && _topSpecialists.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }
}
