import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/features/specialists/domain/entities/specialist.dart';
import 'package:vitrina_app/features/specialists/domain/repositories/specialist_repository.dart';
import 'package:vitrina_app/features/specialists/presentation/viewmodels/specialist_detail_view_model.dart';

class MockSpecialistRepository extends Mock implements SpecialistRepository {}

void main() {
  late MockSpecialistRepository repo;
  late SpecialistDetailViewModel vm;

  const specialistId = '20000000-0000-0000-0000-000000000001';
  const specialist = Specialist(
    id: specialistId,
    organizationId: '00000000-0000-0000-0000-000000000001',
    displayName: 'Ana Torres',
    title: 'Especialista Senior',
    bio: 'Atención personalizada con más de 6 años de trayectoria.',
    yearsExperience: 6,
    phone: '+593999111222',
    whatsapp: '593999111222',
    avgRating: 4.8,
    reviewCount: 12,
  );

  setUp(() {
    repo = MockSpecialistRepository();
    vm = SpecialistDetailViewModel(repo, specialistId: specialistId);
  });

  group('SpecialistDetailViewModel', () {
    test('carga los datos del especialista correctamente', () async {
      when(() => repo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.specialist, specialist);
      verify(() => repo.getSpecialist(specialistId)).called(1);
    });

    test('error notFound pasa a estado error con canRetry en false', () async {
      when(() => repo.getSpecialist(specialistId)).thenThrow(
        const AppException(AppErrorType.notFound, 'No se encontró el elemento solicitado.'),
      );

      await vm.load();

      expect(vm.status, ViewStatus.error);
      expect(vm.specialist, isNull);
      expect(vm.canRetry, isFalse);
      expect(vm.errorMessage, 'No se encontró el elemento solicitado.');
    });

    test('error de red permite reintentar y se recupera al recargar', () async {
      when(() => repo.getSpecialist(specialistId)).thenThrow(
        const AppException(AppErrorType.network, 'Sin conexión'),
      );

      await vm.load();

      expect(vm.status, ViewStatus.error);
      expect(vm.canRetry, isTrue);

      when(() => repo.getSpecialist(specialistId)).thenAnswer((_) async => specialist);

      await vm.load();

      expect(vm.status, ViewStatus.data);
      expect(vm.specialist, specialist);
    });
  });
}
