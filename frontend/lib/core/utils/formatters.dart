import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static String _activeLocale = 'vi_VN';

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'vi_VN',
    symbol: '₫',
    decimalDigits: 0,
  );
  static final NumberFormat _numberVi = NumberFormat.decimalPattern('vi_VN');
  static final NumberFormat _numberEn = NumberFormat.decimalPattern('en_US');
  static final DateFormat _dateTimeVi = DateFormat('dd/MM/yyyy HH:mm', 'vi_VN');
  static final DateFormat _dateTimeEn = DateFormat(
    'MMM d, yyyy HH:mm',
    'en_US',
  );
  static final DateFormat _dateVi = DateFormat('dd/MM/yyyy', 'vi_VN');
  static final DateFormat _dateEn = DateFormat('MMM d, yyyy', 'en_US');
  static final DateFormat _monthEn = DateFormat('MMM yy', 'en_US');

  static String get activeLocale => _activeLocale;

  static void setLocale(String locale) {
    _activeLocale = locale.startsWith('en') ? 'en_US' : 'vi_VN';
  }

  /// VND currency formatting stays unchanged across locales.
  static String currency(num value) => _currency.format(value);

  static String number(num value, {String? locale}) {
    final target = locale ?? 'vi_VN';
    return target.startsWith('en')
        ? _numberEn.format(value)
        : _numberVi.format(value);
  }

  static String dateTime(DateTime value, {String? locale}) {
    final target = locale ?? _activeLocale;
    final local = value.toLocal();
    return target.startsWith('en')
        ? _dateTimeEn.format(local)
        : _dateTimeVi.format(local);
  }

  static String date(DateTime value, {String? locale}) {
    final target = locale ?? _activeLocale;
    final local = value.toLocal();
    return target.startsWith('en')
        ? _dateEn.format(local)
        : _dateVi.format(local);
  }

  static String monthYear(String yearMonth, {String? locale}) {
    final parts = yearMonth.split('-');
    if (parts.length != 2) return yearMonth;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) {
      return yearMonth;
    }

    final target = locale ?? _activeLocale;
    if (target.startsWith('en')) {
      return _monthEn.format(DateTime(year, month));
    }
    final shortYear = parts[0].length >= 4 ? parts[0].substring(2) : parts[0];
    return 'T$month/$shortYear';
  }

  static String inputNumber(num value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  static String stockStatusLabel(String label) => label;
}
