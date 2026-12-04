import 'package:flutter_test/flutter_test.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';

class _ProbeViewModel extends BaseViewModel {
  void goLoading() => setLoading();
  void goLoaded({required bool empty}) => setLoaded(isEmpty: empty);
  void goFailed(Object err) => setFailed(err);
}

void main() {
  test('transiciones idle -> loading -> data / empty / error y canRetry según tipo de error', () {
    final vm = _ProbeViewModel();
    var notifications = 0;
    vm.addListener(() => notifications++);

    expect(vm.status, ViewStatus.idle);
    expect(vm.error, isNull);
    expect(vm.canRetry, isTrue);

    vm.goLoading();
    expect(vm.status, ViewStatus.loading);
    expect(notifications, 1);

    vm.goLoaded(empty: false);
    expect(vm.status, ViewStatus.data);
    expect(vm.error, isNull);
    expect(notifications, 2);

    vm.goLoaded(empty: true);
    expect(vm.status, ViewStatus.empty);
    expect(notifications, 3);

    vm.goFailed(const AppException(AppErrorType.network, 'Sin red'));
    expect(vm.status, ViewStatus.error);
    expect(vm.errorMessage, 'Sin red');
    expect(vm.canRetry, isTrue);
    expect(notifications, 4);

    vm.goFailed(const AppException(AppErrorType.notFound, 'No existe'));
    expect(vm.status, ViewStatus.error);
    expect(vm.errorMessage, 'No existe');
    expect(vm.canRetry, isFalse);
    expect(notifications, 5);
  });

  test('no notifica ni lanza excepción después de dispose', () {
    final vm = _ProbeViewModel();
    var notifications = 0;
    vm.addListener(() => notifications++);

    vm.dispose();

    expect(() => vm.goLoading(), returnsNormally);
    expect(() => vm.goLoaded(empty: false), returnsNormally);
    expect(() => vm.goFailed(Exception('tarde')), returnsNormally);
    expect(notifications, 0);
  });
}
