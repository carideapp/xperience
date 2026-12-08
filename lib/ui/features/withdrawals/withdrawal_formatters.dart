import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';

/// Presentation helpers for withdrawal statuses, types, and timelines.
abstract final class WithdrawalFormatters {
  static String statusLabel(WithdrawalStatus status) {
    return switch (status) {
      WithdrawalStatus.requested => 'Requested',
      WithdrawalStatus.underReview => 'Under Review',
      WithdrawalStatus.approved => 'Approved',
      WithdrawalStatus.processing => 'Processing',
      WithdrawalStatus.paid => 'Paid',
      WithdrawalStatus.rejected => 'Rejected',
      WithdrawalStatus.failed => 'Failed',
      WithdrawalStatus.cancelled => 'Cancelled',
    };
  }

  static XfxBadgeTone statusTone(WithdrawalStatus status) {
    return switch (status) {
      WithdrawalStatus.requested => XfxBadgeTone.neutral,
      WithdrawalStatus.underReview => XfxBadgeTone.warning,
      WithdrawalStatus.approved => XfxBadgeTone.primary,
      WithdrawalStatus.processing => XfxBadgeTone.primary,
      WithdrawalStatus.paid => XfxBadgeTone.success,
      WithdrawalStatus.rejected => XfxBadgeTone.error,
      WithdrawalStatus.failed => XfxBadgeTone.error,
      WithdrawalStatus.cancelled => XfxBadgeTone.neutral,
    };
  }

  static String statusSubtitle(WithdrawalStatus status) {
    return switch (status) {
      WithdrawalStatus.requested => 'Follow the progress of your withdrawal.',
      WithdrawalStatus.underReview => 'Follow the progress of your withdrawal.',
      WithdrawalStatus.approved =>
        'Approved for payout. Payment has not yet completed.',
      WithdrawalStatus.processing => 'Follow the progress of your withdrawal.',
      WithdrawalStatus.paid => 'Your payout has completed.',
      WithdrawalStatus.rejected => 'This request was not approved.',
      WithdrawalStatus.failed => 'The payout could not be completed.',
      WithdrawalStatus.cancelled =>
        'This request was cancelled before payout.',
    };
  }

  static String typeLabel(WithdrawalType type) {
    return switch (type) {
      WithdrawalType.profit => 'Profit withdrawal',
      WithdrawalType.capital => 'Matured capital withdrawal',
      WithdrawalType.directReferral => 'Direct referral withdrawal',
      WithdrawalType.profitShare => 'Profit share withdrawal',
    };
  }

  static String shortTypeLabel(WithdrawalType type) {
    return switch (type) {
      WithdrawalType.profit => 'Profit',
      WithdrawalType.capital => 'Matured capital',
      WithdrawalType.directReferral => 'Direct referral',
      WithdrawalType.profitShare => 'Profit share',
    };
  }

  static String timelineSummary(WithdrawalRecord record) {
    if (record.statusTimeline.isNotEmpty) {
      return record.statusTimeline
          .map((step) => step.status)
          .where((s) => s.trim().isNotEmpty)
          .join(' → ');
    }
    return switch (record.status) {
      WithdrawalStatus.requested => 'Requested',
      WithdrawalStatus.underReview => 'Requested → Under Review',
      WithdrawalStatus.approved => 'Requested → Under Review → Approved',
      WithdrawalStatus.processing =>
        'Requested → Under Review → Approved → Processing',
      WithdrawalStatus.paid =>
        'Requested → Under Review → Approved → Paid',
      WithdrawalStatus.rejected => 'Reviewed · Request not approved',
      WithdrawalStatus.failed => 'Provider error · Funds remain tracked',
      WithdrawalStatus.cancelled => 'Cancelled · Eligible funds restored',
    };
  }

  static String windowHoursSummary(WithdrawalWindowStatus status) {
    final open = status.openTimeLabel;
    final close = status.closeTimeLabel;
    if (open != null && close != null) {
      return '$open–$close (${status.businessTimezone})';
    }
    return status.businessTimezone;
  }

  static String nextWindowSummary(WithdrawalWindowStatus status) {
    final next = status.nextWindowOpensAt;
    if (next == null) {
      return 'Next window schedule is currently unavailable.';
    }
    final datePart = AppFormatters.formatDate(next);
    final hours = windowHoursSummary(status);
    return '$datePart · $hours';
  }
}

/// Directory entry for payout bank selection.
class BankDirectoryItem {
  const BankDirectoryItem({
    required this.code,
    required this.name,
    required this.currency,
  });

  final String code;
  final String name;
  final AppCurrency currency;
}

/// Standard CBN-licensed Nigerian payout institutions for NGN payouts.
const List<BankDirectoryItem> kDefaultPayoutBanks = [
  BankDirectoryItem(code: '044', name: 'Access Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '058', name: 'GTBank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '011', name: 'First Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(
    code: '033',
    name: 'United Bank for Africa',
    currency: AppCurrency.ngn,
  ),
  BankDirectoryItem(code: '057', name: 'Zenith Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '070', name: 'Fidelity Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '214', name: 'FCMB', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '032', name: 'Union Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '232', name: 'Sterling Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '221', name: 'Stanbic IBTC', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '035', name: 'Wema Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '050', name: 'Ecobank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '076', name: 'Polaris Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '082', name: 'Keystone Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '50211', name: 'Kuda Bank', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '999992', name: 'OPay', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '999991', name: 'PalmPay', currency: AppCurrency.ngn),
  BankDirectoryItem(code: '50515', name: 'Moniepoint', currency: AppCurrency.ngn),
];
