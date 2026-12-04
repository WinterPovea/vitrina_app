import '../../../../core/state/base_view_model.dart';
import '../../domain/entities/review.dart';
import '../../domain/repositories/review_repository.dart';

/// Estado de la lista de reseñas de un especialista.
class ReviewListViewModel extends BaseViewModel {
  ReviewListViewModel(
    this._repository, {
    required this.specialistId,
  });

  final ReviewRepository _repository;
  final String specialistId;

  List<Review> _reviews = const [];

  List<Review> get reviews => _reviews;

  Future<void> load() async {
    setLoading();
    try {
      _reviews = await _repository.getBySpecialist(specialistId);
      setLoaded(isEmpty: _reviews.isEmpty);
    } catch (e) {
      setFailed(e);
    }
  }
}
