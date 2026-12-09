import 'package:intl/intl.dart';

class Formatters {
  static final NumberFormat _rupiahFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String rupiah(int amount) => _rupiahFormat.format(amount);
  static String currency(int amount) => rupiah(amount);

  static String rupiahCompact(int amount) {
    if (amount >= 1000000) {
      return 'Rp ${(amount / 1000000).toStringAsFixed(1)}jt';
    } else if (amount >= 1000) {
      return 'Rp ${(amount / 1000).toStringAsFixed(0)}rb';
    }
    return rupiah(amount);
  }

  static String date(DateTime dt) {
    try {
      return DateFormat('dd MMM yyyy', 'id_ID').format(dt);
    } catch (_) {
      return DateFormat('dd MMM yyyy').format(dt);
    }
  }

  static String time(DateTime dt) => DateFormat('HH:mm').format(dt);

  static String dateTime(DateTime dt) {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dt);
    } catch (_) {
      return DateFormat('dd MMM yyyy, HH:mm').format(dt);
    }
  }

  static String shortDate(DateTime dt) {
    try {
      return DateFormat('dd/MM', 'id_ID').format(dt);
    } catch (_) {
      return DateFormat('dd/MM').format(dt);
    }
  }
}
