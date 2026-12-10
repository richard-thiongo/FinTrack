import 'package:intl/intl.dart';

/// Shared number and compact date/time formatting helpers.
class BudgetFormatters {
  BudgetFormatters._();

  static final NumberFormat _wholeFormat = NumberFormat('#,##0');
  static final NumberFormat _decimalFormat = NumberFormat('#,##0.##');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _dayTimeFormat = DateFormat('MMM d · h:mm a');
  static final DateFormat _shortDateFormat = DateFormat('MMM d');
  static final DateFormat _dayHeaderFormat = DateFormat('EEE, MMM d');

  /// Formats monetary values cleanly (e.g. `5,000`, `1,250.5`).
  static String money(double amount) {
    final absVal = amount.abs();
    final formatted = absVal % 1 == 0
        ? _wholeFormat.format(absVal)
        : _decimalFormat.format(absVal);
    return amount < 0 ? '-$formatted' : formatted;
  }

  /// Formats an expense timestamp compactly (`2:15 PM` if today, `Dec 3 · 6:40 PM` otherwise).
  static String dateTime(DateTime dt, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    if (_isSameDay(dt, ref)) {
      return _timeFormat.format(dt);
    }
    final yesterday = ref.subtract(const Duration(days: 1));
    if (_isSameDay(dt, yesterday)) {
      return 'Yesterday · ${_timeFormat.format(dt)}';
    }
    return _dayTimeFormat.format(dt);
  }

  /// Formats a calendar day header (`Today`, `Yesterday`, or `Thu, Dec 3`).
  static String dayLabel(DateTime day, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    if (_isSameDay(day, ref)) {
      return 'Today';
    }
    final yesterday = ref.subtract(const Duration(days: 1));
    if (_isSameDay(day, yesterday)) {
      return 'Yesterday';
    }
    return _dayHeaderFormat.format(day);
  }

  /// Formats a compact week range (`Dec 4` or `Nov 30 – Dec 6`).
  static String weekRange(DateTime start, DateTime? end) {
    if (end == null || _isSameDay(start, end)) {
      return _shortDateFormat.format(start);
    }
    return '${_shortDateFormat.format(start)} – ${_shortDateFormat.format(end)}';
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
