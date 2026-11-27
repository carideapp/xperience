import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xperiencefx/core/theme/theme.dart';
import 'package:xperiencefx/core/utils/formatters.dart';
import 'package:xperiencefx/core/utils/validators.dart';
import 'package:xperiencefx/core/widgets/widgets.dart';
import 'package:xperiencefx/domain/models/models.dart';

void main() {
  group('Centralised Design System', () {
    test('Light and dark themes provide semantic colors and typography extensions', () {
      final light = AppTheme.light;
      final dark = AppTheme.dark;

      expect(light.extension<AppSemanticColors>(), isNotNull);
      expect(light.extension<AppTypographyExtension>(), isNotNull);
      expect(dark.extension<AppSemanticColors>(), isNotNull);
      expect(dark.extension<AppTypographyExtension>(), isNotNull);
      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
    });
  });

  group('Financial Formatters & Currency Separation', () {
    test('Distinguishes genuine zero from missing/null values', () {
      expect(
        AppFormatters.formatCurrency(0.0, currency: AppCurrency.ngn),
        '₦0.00',
      );
      expect(
        AppFormatters.formatCurrency(0.0, currency: AppCurrency.usd),
        '\$0.00',
      );
      expect(
        AppFormatters.formatCurrency(
          null,
          currency: AppCurrency.ngn,
          unavailableLabel: 'Price not configured',
        ),
        'Price not configured',
      );
    });

    test('Formats positive and negative percentages accurately', () {
      expect(AppFormatters.formatPercentage(1.25), '+1.25%');
      expect(AppFormatters.formatPercentage(-0.8), '-0.80%');
      expect(AppFormatters.formatPercentage(0.0), '0.00%');
      expect(AppFormatters.formatPercentage(null), '—');
    });
  });

  group('Subscription & Package Business Rules', () {
    test('PackageConfig reports unconfigured when price or validity is null', () {
      const unconfigured = PackageConfig(
        id: 'xfx_smart',
        name: 'XFX SMART',
        description: 'AI-powered automated trading.',
        subscriptionPriceNgn: null,
        subscriptionPriceUsd: null,
        validityMonths: null,
        riskClassification: 'Lower risk',
        tradingApproach: 'AI-powered automated trading',
        availableDurationsMonths: [1, 3, 6],
        isAvailable: true,
      );

      expect(unconfigured.isConfiguredFor(AppCurrency.ngn), isFalse);
      expect(unconfigured.isConfiguredFor(AppCurrency.usd), isFalse);
    });

    test('SubscriptionRecord.remainingFullMonths respects calendar expiry', () {
      final now = DateTime.now();
      final tenMonthsOut = DateTime(now.year, now.month + 10, now.day + 1);
      final sub = SubscriptionRecord(
        id: 'sub-1',
        userId: 'user-1',
        packageId: 'xfx_smart',
        packageName: 'XFX SMART',
        pricePaid: 25000,
        currency: AppCurrency.ngn,
        validityMonths: 12,
        startDate: now.subtract(const Duration(days: 60)),
        expiryDate: tenMonthsOut,
        status: SubscriptionStatus.active,
      );

      expect(sub.isActive, isTrue);
      expect(sub.remainingFullMonths, 10);
    });
  });

  group('Validators', () {
    test('Rejects invalid amounts, emails, and short passwords', () {
      expect(AppValidators.email('bad-email'), isNotNull);
      expect(AppValidators.email('ada@example.com'), isNull);
      expect(AppValidators.amount('0'), isNotNull);
      expect(AppValidators.amount('-50'), isNotNull);
      expect(AppValidators.amount('5000'), isNull);
      expect(AppValidators.password('short'), isNotNull);
      expect(AppValidators.password('StrongPass1'), isNull);
    });
  });

  group('Shared State Views', () {
    testWidgets('XfxStateView renders unavailable and empty states honestly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: XfxStateView(
              kind: XfxStateKind.unavailable,
              title: 'Price not configured',
              message: 'This package is not available for purchase yet.',
            ),
          ),
        ),
      );

      expect(find.text('Price not configured'), findsOneWidget);
      expect(find.text('This package is not available for purchase yet.'), findsOneWidget);
    });
  });
}
