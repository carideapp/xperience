import 'package:intl/intl.dart';

/// Supported platform currencies (kept strictly separate per specification).
enum AppCurrency {
  ngn('NGN', '₦'),
  usd('USD', '\$');

  const AppCurrency(this.code, this.symbol);
  final String code;
  final String symbol;

  static AppCurrency fromCode(String? code) {
    return switch (code?.toUpperCase()) {
      'USD' => AppCurrency.usd,
      _ => AppCurrency.ngn,
    };
  }
}

/// Formatting helpers for financial amounts, percentages, and dates.
///
/// Distinguishes genuine zero (`0.0`) from `null` (unavailable/unconfigured).
abstract final class AppFormatters {
  static String formatCurrency(
    double? amount, {
    required AppCurrency currency,
    int decimalDigits = 2,
    bool showPlusSign = false,
    String unavailableLabel = 'Unavailable',
  }) {
    if (amount == null) return unavailableLabel;
    final formatter = NumberFormat.currency(
      locale: 'en_US',
      symbol: currency.symbol,
      decimalDigits: decimalDigits,
    );
    final absFormatted = formatter.format(amount.abs());
    if (amount < 0) return '-$absFormatted';
    if (amount > 0 && showPlusSign) return '+$absFormatted';
    return absFormatted;
  }

  static String formatPercentage(
    double? value, {
    int decimalDigits = 2,
    bool showPlusSign = true,
    String unavailableLabel = '—',
  }) {
    if (value == null) return unavailableLabel;
    final formatted = value.abs().toStringAsFixed(decimalDigits);
    if (value < 0) return '-$formatted%';
    if (value > 0 && showPlusSign) return '+$formatted%';
    return '$formatted%';
  }

  static String formatDate(DateTime? date, {String fallback = '—'}) {
    if (date == null) return fallback;
    return DateFormat('dd MMM yyyy').format(date.toLocal());
  }

  static String formatDateTime(DateTime? date, {String fallback = '—'}) {
    if (date == null) return fallback;
    return DateFormat('dd MMM yyyy · HH:mm').format(date.toLocal());
  }

  static String formatShortDate(DateTime? date, {String fallback = '—'}) {
    if (date == null) return fallback;
    return DateFormat('dd MMM').format(date.toLocal());
  }

  static String maskEmail(String email) {
    final parts = email.split('@');
    if (parts.length != 2 || parts[0].isEmpty) return email;
    final name = parts[0];
    final visible = name.length <= 2 ? name[0] : name.substring(0, 2);
    return '$visible***@${parts[1]}';
  }
}
