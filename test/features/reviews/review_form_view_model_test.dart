import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/reviews/domain/entities/review.dart';
import 'package:vitrina_app/features/reviews/domain/repositories/review_repository.dart';
import 'package:vitrina_app/features/reviews/presentation/viewmodels/review_form_view_model.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  late MockReviewRepository repo;
  late ReviewFormViewModel vm;

  const appointmentId = 'appt-1';
  const specialistId = '20000000-0000-0000-0000-000000000001';
  final createdReview = Review(
    id: 'rev-1',
    specialistId: specialistId,
    rating: 5,
    createdAt: DateTime.utc(2026, 3, 20),
    authorName: 'Cliente Demo',
    comment: 'Muy buena atención.',
  );

  setUp(() {
    repo = MockReviewRepository();
    vm = ReviewFormViewModel(
      repo,
      appointmentId: appointmentId,
      specialistId: specialistId,
    );
  });

  group('ReviewFormViewModel', () {
    test('rating 0 devuelve false con error de validación y no llama a create', () async {
      final result = await vm.submit('Gran servicio');

      expect(result, isFalse);
      expect(vm.errorMessage, isNotNull);
      expect(vm.isSubmitting, isFalse);
      verifyZeroInteractions(repo);
    });

    test('comentario mayor a 500 caracteres falla validación y no llama a create', () async {
      vm.setRating(4);
      final longComment = 'a' * 501;

      final result = await vm.submit(longComment);

      expect(result, isFalse);
      expect(vm.errorMessage, contains('500'));
      expect(vm.isSubmitting, isFalse);
      verifyZeroInteractions(repo);
    });

    test('envío válido crea la reseña y devuelve true', () async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenAnswer((_) async => createdReview);

      vm.setRating(5);
      final result = await vm.submit('  Muy buena atención.  ');

      expect(result, isTrue);
      expect(vm.errorMessage, isNull);
      expect(vm.isSubmitting, isFalse);
      verify(() => repo.create(
            appointmentId: appointmentId,
            specialistId: specialistId,
            rating: 5,
            comment: 'Muy buena atención.',
          )).called(1);
    });

    test('comentario vacío o en blanco se envía como null', () async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenAnswer((_) async => createdReview);

      vm.setRating(4);
      final result = await vm.submit('   ');

      expect(result, isTrue);
      verify(() => repo.create(
            appointmentId: appointmentId,
            specialistId: specialistId,
            rating: 4,
            comment: null,
          )).called(1);
    });

    test('conflicto (reseña duplicada 23505) expone mensaje y devuelve false', () async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenThrow(const AppException(AppErrorType.conflict, 'Ese registro ya existe.'));

      vm.setRating(5);
      final result = await vm.submit('Excelente');

      expect(result, isFalse);
      expect(vm.errorMessage, 'Ese registro ya existe.');
      expect(vm.isSubmitting, isFalse);
    });

    test('error del trigger P0001 expone mensaje legible y devuelve false', () async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenThrow(
        const AppException(
          AppErrorType.validation,
          'Solo puedes reseñar turnos completados tuyos',
        ),
      );

      vm.setRating(3);
      final result = await vm.submit('Comentario');

      expect(result, isFalse);
      expect(vm.errorMessage, 'Solo puedes reseñar turnos completados tuyos');
      expect(vm.isSubmitting, isFalse);
    });

    test('error de red expone mensaje y rehabilita el envío', () async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenThrow(
        const AppException(
          AppErrorType.network,
          'Sin conexión. Revisa tu internet e inténtalo de nuevo.',
        ),
      );

      vm.setRating(5);
      final result = await vm.submit('Bien');

      expect(result, isFalse);
      expect(vm.errorMessage, contains('Sin conexión'));
      expect(vm.isSubmitting, isFalse);
    });
  });
}
