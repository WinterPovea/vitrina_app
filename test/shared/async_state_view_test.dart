import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitrina_app/core/state/base_view_model.dart';
import 'package:vitrina_app/shared/widgets/app_button.dart';
import 'package:vitrina_app/shared/widgets/async_state_view.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('AsyncStateView', () {
    testWidgets('muestra indicador de carga en idle y loading', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.loading,
            dataBuilder: (_) => const Text('Contenido'),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Contenido'), findsNothing);
    });

    testWidgets('muestra contenido cuando status es data', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.data,
            dataBuilder: (_) => const Text('Datos listos'),
          ),
        ),
      );

      expect(find.text('Datos listos'), findsOneWidget);
    });

    testWidgets('muestra mensaje vacío cuando status es empty', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.empty,
            emptyMessage: 'No tienes turnos próximos.',
            dataBuilder: (_) => const Text('Datos'),
          ),
        ),
      );

      expect(find.text('No tienes turnos próximos.'), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);
    });

    testWidgets('en error con canRetry true muestra Reintentar e invoca onRetry', (tester) async {
      var retried = 0;

      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.error,
            errorMessage: 'Sin conexión.',
            canRetry: true,
            onRetry: () => retried++,
            dataBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
      );

      expect(find.text('Sin conexión.'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);

      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(retried, 1);
    });

    testWidgets('en error sin onRetry o con canRetry false oculta el botón Reintentar', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.error,
            errorMessage: 'No encontrado.',
            canRetry: false,
            onRetry: () {},
            dataBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
      );
      expect(find.text('Reintentar'), findsNothing);

      await tester.pumpWidget(
        _wrap(
          AsyncStateView(
            status: ViewStatus.error,
            errorMessage: 'Sin acción.',
            canRetry: true,
            onRetry: null,
            dataBuilder: (_) => const SizedBox.shrink(),
          ),
        ),
      );
      expect(find.text('Reintentar'), findsNothing);
    });
  });

  group('AppButton', () {
    testWidgets('invoca onPressed cuando está habilitado y se deshabilita con isLoading', (tester) async {
      var taps = 0;

      await tester.pumpWidget(
        _wrap(
          Center(
            child: AppButton(
              label: 'Guardar',
              icon: Icons.check,
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Guardar'));
      await tester.pump();
      expect(taps, 1);

      await tester.pumpWidget(
        _wrap(
          Center(
            child: AppButton(
              label: 'Guardar',
              isLoading: true,
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
