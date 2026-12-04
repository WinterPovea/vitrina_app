import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/reviews/domain/entities/review.dart';
import 'package:vitrina_app/features/reviews/domain/repositories/review_repository.dart';
import 'package:vitrina_app/features/reviews/presentation/viewmodels/review_list_view_model.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockReviewRepository repo;
  late ReviewListViewModel vm;

  const specialistId = '20000000-0000-0000-0000-000000000001';
  final review = Review(
    id: 'rev-1',
    specialistId: specialistId,
    rating: 5,
    createdAt: DateTime.utc(2026, 3, 15, 14, 30),
    authorName: 'Camila Morales',
    comment: 'Excelente puntualidad y trato.',
  );

  setUp(() {
    repo = MockReviewRepository();
    vm = ReviewListViewModel(repo, specialistId: specialistId);
  });

  group('ReviewListViewModel', () {
    test('carga la lista de reseñas correctamente', () async {
      when(() => repo.getBySpecialist(specialistId)).thenAnswer((_) async => [review]);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.reviews, hasLength(1));
      expect(vm.reviews.first.authorName, 'Camila Morales');
      verify(() => repo.getBySpecialist(specialistId)).called(1);
    });

    test('pasa a estado vacío cuando no hay reseñas', () async {
      when(() => repo.getBySpecialist(specialistId)).thenAnswer((_) async => const []);

      await vm.load();

      expect(vm.status, ViewStatus.empty);
      expect(vm.reviews, isEmpty);
    });

    test('error de red permite reintentar y se recupera al recargar', () async {
      when(() => repo.getBySpecialist(specialistId)).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión'),
      );

      await vm.load();

      expect(vm.status, ViewStatus.error);
      expect(vm.canRetry, isTrue);

      when(() => repo.getBySpecialist(specialistId)).thenAnswer((_) async => [review]);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.reviews, hasLength(1));
    });
  });
}
