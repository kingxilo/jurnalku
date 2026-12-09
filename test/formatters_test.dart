import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kopi_jurnal/core/utils/formatters.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('Formatters Tests', () {
    test('rupiah formats correctly', () {
      expect(Formatters.rupiah(15000), 'Rp 15.000');
      expect(Formatters.rupiah(0), 'Rp 0');
    });

    test('date formats with Indonesian locale without error', () {
      final dt = DateTime(2025, 8, 17, 10, 30);
      final formatted = Formatters.date(dt);
      expect(formatted, contains('Agu'));
      expect(formatted, contains('2025'));
    });

    test('dateTime formats with Indonesian locale without error', () {
      final dt = DateTime(2025, 8, 17, 10, 30);
      final formatted = Formatters.dateTime(dt);
      expect(formatted, contains('Agu'));
      expect(formatted, contains('10:30'));
    });

    test('shortDate formats correctly', () {
      final dt = DateTime(2025, 8, 17);
      expect(Formatters.shortDate(dt), '17/08');
    });

    test('time formats correctly', () {
      final dt = DateTime(2025, 8, 17, 9, 5);
      expect(Formatters.time(dt), '09:05');
    });
  });
}
