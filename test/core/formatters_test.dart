import 'package:flutter_test/flutter_test.dart';
import 'package:vitrina_app/core/utils/formatters.dart';
import 'package:vitrina_app/core/utils/validators.dart';

void main() {
  group('Formatters', () {
    test('price formatea con dos decimales y símbolo configurable', () {
      expect(Formatters.price(45), r'$45.00');
      expect(Formatters.price(12.5, symbol: 'USD '), 'USD 12.50');
    });

    test('duration formatea minutos, horas exactas y horas con minutos', () {
      expect(Formatters.duration(30), '30 min');
      expect(Formatters.duration(60), '1h');
      expect(Formatters.duration(90), '1h 30min');
      expect(Formatters.duration(135), '2h 15min');
    });

    test('weekdayShort, monthName e isoDate formatean fechas correctamente', () {
      final mondayJan = DateTime(2026, 1, 5); // Lunes 5 de enero de 2026
      final sundayDec = DateTime(2026, 12, 6); // Domingo 6 de diciembre de 2026

      expect(Formatters.weekdayShort(mondayJan), 'LUN');
      expect(Formatters.monthName(mondayJan), 'enero');
      expect(Formatters.isoDate(mondayJan), '2026-01-05');

      expect(Formatters.weekdayShort(sundayDec), 'DOM');
      expect(Formatters.monthName(sundayDec), 'diciembre');
      expect(Formatters.isoDate(sundayDec), '2026-12-06');
    });

    test('time y dateLong convierten a hora local y rellenan con ceros', () {
      final local = DateTime(2026, 3, 8, 9, 5);
      expect(Formatters.time(local), '09:05');
      expect(Formatters.dateLong(local), '8 de marzo, 09:05');

      final utcEquivalent = local.toUtc();
      expect(Formatters.time(utcEquivalent), '09:05');
      expect(Formatters.dateLong(utcEquivalent), '8 de marzo, 09:05');
    });
  });

  group('Validators (casos adicionales)', () {
    test('required rechaza nulos y espacios en blanco con nombre del campo', () {
      expect(Validators.required(null, field: 'El nombre'), 'El nombre es obligatorio');
      expect(Validators.required('   ', field: 'El nombre'), 'El nombre es obligatorio');
      expect(Validators.required('Ana', field: 'El nombre'), isNull);
    });

    test('email y phone validan bordes de formato y longitud', () {
      expect(Validators.email('  '), 'El correo es obligatorio');
      expect(Validators.email('usuario@dominio.ec'), isNull);
      expect(Validators.phone('123456'), 'Teléfono no válido');
      expect(Validators.phone('+593 (99) 123-4567'), isNull);
      expect(Validators.phone('1234567890123456'), 'Teléfono no válido');
    });
  });
}
