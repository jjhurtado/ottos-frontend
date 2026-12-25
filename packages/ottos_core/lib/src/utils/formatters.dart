import 'package:intl/intl.dart';

import 'business_time.dart';

/// Number and date formats for the Spanish interface (Cuba).
abstract final class Formatters {
  static const _locale = 'es';

  /// The beneficiary's name trimmed, or null when there is none (null, empty or
  /// only spaces): the one rule for "no name, the code alone" (REQ-019 BR-2).
  static String? cleanName(String? name) {
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static String money(num? amount, String? currency) {
    if (amount == null) return '';
    final number = NumberFormat.decimalPatternDigits(locale: _locale, decimalDigits: 2).format(amount);
    return currency == null ? number : '$number $currency';
  }

  /// `5 nov 2026`. Instants (UTC, as the API sends them) are shown in the
  /// business time zone; a plain date or wall clock (a local [DateTime], e.g. a
  /// due date or a picked day) is shown as it is, never shifted.
  static String date(DateTime? value) => value == null ? '' : DateFormat.yMMMd(_locale).format(_wall(value));

  /// `5 nov 2026 14:05`, in business time as [date] says.
  static String dateTime(DateTime? value) =>
      value == null ? '' : DateFormat.yMMMd(_locale).add_Hm().format(_wall(value));

  /// `14:05`, in business time as [date] says.
  static String time(DateTime? value) => value == null ? '' : DateFormat.Hm(_locale).format(_wall(value));

  /// `1 oct – 5 nov`: a range of days, with their year only when it is not this one.
  static String days(DateTime from, DateTime to) {
    final year = BusinessTime.today().year;
    final format = from.year == year && to.year == year ? DateFormat.MMMd(_locale) : DateFormat.yMMMd(_locale);
    return {format.format(from), format.format(to)}.join(' – ');
  }

  static DateTime _wall(DateTime value) => value.isUtc ? BusinessTime.of(value) : value;

  /// `yyyy-MM-dd`, as the API expects in query parameters.
  static String apiDate(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

  /// Wall-clock date and time without a zone, as the API takes the business's local time.
  static String apiLocalDateTime(DateTime value) => DateFormat("yyyy-MM-dd'T'HH:mm:ss").format(value);
}
