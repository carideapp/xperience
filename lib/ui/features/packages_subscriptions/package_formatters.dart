import '../../../core/utils/formatters.dart';
import '../../../domain/models/models.dart';

/// Shared formatting helpers for package configuration and subscription records.
abstract final class PackageDisplayFormatters {
  static String formatPrice(
    PackageConfig package,
    AppCurrency currency, {
    String unconfiguredLabel = 'Price not configured',
  }) {
    final price = package.priceFor(currency);
    if (price == null) return unconfiguredLabel;
    return AppFormatters.formatCurrency(
      price,
      currency: currency,
      decimalDigits: 0,
      unavailableLabel: unconfiguredLabel,
    );
  }

  static String formatPriceWithValidity(
    PackageConfig package,
    AppCurrency currency,
  ) {
    final price = package.priceFor(currency);
    final months = package.validityMonths;
    if (price == null || months == null) {
      return 'Price not configured';
    }
    final formatted = AppFormatters.formatCurrency(
      price,
      currency: currency,
      decimalDigits: 0,
    );
    return '$formatted / $months ${months == 1 ? 'month' : 'months'}';
  }

  static String formatValidity(int? months) {
    if (months == null) return 'Not configured';
    return '$months ${months == 1 ? 'month' : 'months'}';
  }

  static String formatIndicativeReturn(
    PackageConfig package, {
    bool includeSuffix = false,
  }) {
    final min = package.indicativeMonthlyReturnMin;
    final max = package.indicativeMonthlyReturnMax;
    if (min == null || max == null) {
      return 'Not configured';
    }
    final minStr = AppFormatters.formatPercentage(
      min,
      decimalDigits: 0,
      showPlusSign: false,
    );
    final maxStr = AppFormatters.formatPercentage(
      max,
      decimalDigits: 0,
      showPlusSign: false,
    );
    final range = '${minStr.replaceAll('%', '')}–$maxStr';
    return includeSuffix ? '$range indicative monthly return' : range;
  }

  static String formatRemainingPeriod(SubscriptionRecord record) {
    final months = record.remainingFullMonths;
    if (months >= 1) {
      return '$months ${months == 1 ? 'month' : 'months'} remaining';
    }
    final days = record.remainingDays;
    return '$days ${days == 1 ? 'day' : 'days'} remaining';
  }

  static String statusLabel(SubscriptionStatus status) {
    return switch (status) {
      SubscriptionStatus.active => 'Active',
      SubscriptionStatus.expiringSoon => 'Expiring soon',
      SubscriptionStatus.expired => 'Expired',
      SubscriptionStatus.pendingPayment => 'Pending payment',
      SubscriptionStatus.cancelled => 'Cancelled',
    };
  }

  static String paymentMethodLabel(String method) {
    return switch (method.toLowerCase()) {
      'wallet' => 'Wallet balance',
      'bank_transfer' || 'bank transfer' => 'Bank transfer',
      'card' => 'Debit / Credit card',
      'ussd' => 'USSD',
      _ => method,
    };
  }
}
