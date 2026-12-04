import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vitrina_app/core/config/brand.dart';
import 'package:vitrina_app/core/theme/app_spacing.dart';
import 'package:vitrina_app/features/appointments/domain/entities/appointment.dart';
import 'package:vitrina_app/features/appointments/presentation/widgets/appointment_status_chip.dart';
import 'package:vitrina_app/shared/widgets/app_button.dart';
import 'package:vitrina_app/shared/widgets/app_choice_chip.dart';
import 'package:vitrina_app/shared/widgets/rating_badge.dart';
import 'package:vitrina_app/shared/widgets/time_slot_chip.dart';

/// Tema ligero de prueba sin GoogleFonts (evita red en tests) con la paleta y tamaños reales.
ThemeData _testA11yTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Brand.primary,
    onPrimary: Brand.canvas,
    secondary: Brand.secondary,
    onSecondary: Brand.primary,
    tertiary: Brand.tertiary,
    onTertiary: Brand.foreground,
    error: Brand.error,
    onError: Colors.white,
    surface: Colors.white,
    onSurface: Brand.foreground,
    onSurfaceVariant: Brand.muted,
    outline: Brand.secondary,
    surfaceContainerHighest: Brand.inputFill,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.canvas,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(120, AppSpacing.minTap),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: Brand.primary,
      side: BorderSide(color: Brand.secondary),
      showCheckmark: false,
    ),
  );
}

Widget _wrapA11y(Widget child) {
  return MaterialApp(
    theme: _testA11yTheme(),
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: child,
        ),
      ),
    ),
  );
}

Future<void> _verifyAllGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

void main() {
  testWidgets('TimeSlotChip cumple tamaño táctil >= 48dp, etiqueta y contraste', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11y(
          TimeSlotChip(
            label: '10:30',
            selected: true,
            onTap: () {},
          ),
        ),
      );
      await _verifyAllGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('AppChoiceChip seleccionado y no seleccionado cumple guías de accesibilidad', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11y(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppChoiceChip(
                label: 'Todos',
                selected: true,
                onSelected: (_) {},
              ),
              const SizedBox(width: 16),
              AppChoiceChip(
                label: 'General',
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      );
      await _verifyAllGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('RatingBadge con reseñas cumple etiqueta semántica y contraste', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11y(
          const RatingBadge(rating: 4.8, count: 12),
        ),
      );
      await _verifyAllGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('AppButton cumple tamaño táctil >= 48dp, etiqueta y contraste', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11y(
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: 'Confirmar turno',
              icon: Icons.check_circle_outline,
              onPressed: () {},
            ),
          ),
        ),
      );
      await _verifyAllGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('AppointmentStatusChip cumple contraste >= 4.5:1 en los 4 estados', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrapA11y(
          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AppointmentStatusChip(status: AppointmentStatus.pending),
              AppointmentStatusChip(status: AppointmentStatus.confirmed),
              AppointmentStatusChip(status: AppointmentStatus.completed),
              AppointmentStatusChip(status: AppointmentStatus.cancelled),
            ],
          ),
        ),
      );
      await _verifyAllGuidelines(tester);
    } finally {
      handle.dispose();
    }
  });
}
