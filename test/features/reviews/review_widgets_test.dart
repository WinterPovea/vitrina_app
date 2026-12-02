import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:vitrina_app/core/error/app_exception.dart';
import 'package:vitrina_app/features/reviews/domain/entities/review.dart';
import 'package:vitrina_app/features/reviews/domain/repositories/review_repository.dart';
import 'package:vitrina_app/features/reviews/presentation/widgets/review_form_sheet.dart';
import 'package:vitrina_app/features/reviews/presentation/widgets/review_tile.dart';
import 'package:vitrina_app/features/reviews/presentation/widgets/star_rating_input.dart';

class MockReviewRepository extends Mock implements ReviewRepository {}

void main() {
  group('ReviewTile', () {
    testWidgets('muestra autor, fecha formateada, calificación y comentario', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final review = Review(
          id: 'r1',
          specialistId: 's1',
          rating: 4,
          createdAt: DateTime(2026, 3, 15),
          authorName: 'Sofía Méndez',
          comment: 'Excelente servicio.',
        );

        await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: ReviewTile(review: review))),
        );

        expect(find.text('Sofía Méndez'), findsOneWidget);
        expect(find.text('15 de marzo de 2026'), findsOneWidget);
        expect(find.text('Excelente servicio.'), findsOneWidget);
        expect(find.bySemanticsLabel('Calificación 4 de 5'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('usa "Cliente" cuando authorName es nulo', (tester) async {
      final review = Review(
        id: 'r2',
        specialistId: 's1',
        rating: 5,
        createdAt: DateTime(2026, 1, 5),
      );

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: ReviewTile(review: review))),
      );

      expect(find.text('Cliente'), findsOneWidget);
    });
  });

  group('StarRatingInput', () {
    testWidgets('renderiza 5 botones táctiles >= 48dp y notifica el valor elegido', (tester) async {
      var selected = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              rating: selected,
              onChanged: (value) => selected = value,
            ),
          ),
        ),
      );

      final buttons = find.byType(IconButton);
      expect(buttons, findsNWidgets(5));

      for (var i = 0; i < 5; i++) {
        final size = tester.getSize(buttons.at(i));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }

      await tester.tap(find.byTooltip('4 estrellas'));
      await tester.pump();
      expect(selected, 4);
    });
  });

  group('showReviewFormSheet', () {
    late MockReviewRepository repo;

    setUp(() {
      repo = MockReviewRepository();
    });

    testWidgets('envía reseña válida y devuelve true al cerrar', (tester) async {
      final created = Review(
        id: 'rev-1',
        specialistId: 'spec-1',
        rating: 5,
        createdAt: DateTime(2026, 3, 20),
        comment: 'Excelente trato',
      );
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenAnswer((_) async => created);

      bool? sheetResult;

      await tester.pumpWidget(
        Provider<ReviewRepository>.value(
          value: repo,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    sheetResult = await showReviewFormSheet(
                      context,
                      appointmentId: 'appt-1',
                      specialistId: 'spec-1',
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('5 estrellas'));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), 'Excelente trato');
      await tester.ensureVisible(find.text('Enviar reseña'));
      await tester.tap(find.text('Enviar reseña'));
      await tester.pumpAndSettle();

      expect(sheetResult, isTrue);
      verify(() => repo.create(
            appointmentId: 'appt-1',
            specialistId: 'spec-1',
            rating: 5,
            comment: 'Excelente trato',
          )).called(1);
    });

    testWidgets('muestra error en conflicto sin cerrar la hoja', (tester) async {
      when(() => repo.create(
            appointmentId: any(named: 'appointmentId'),
            specialistId: any(named: 'specialistId'),
            rating: any(named: 'rating'),
            comment: any(named: 'comment'),
          )).thenThrow(const AppException(AppErrorType.conflict, 'Ese registro ya existe.'));

      await tester.pumpWidget(
        Provider<ReviewRepository>.value(
          value: repo,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    await showReviewFormSheet(
                      context,
                      appointmentId: 'appt-1',
                      specialistId: 'spec-1',
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('3 estrellas'));
      await tester.pump();
      await tester.ensureVisible(find.text('Enviar reseña'));
      await tester.tap(find.text('Enviar reseña'));
      await tester.pumpAndSettle();

      expect(find.text('Ese registro ya existe.'), findsOneWidget);
      expect(find.text('Dejar reseña'), findsOneWidget);
    });
  });
}
