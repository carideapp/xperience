import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xperiencefx/core/theme/theme.dart';
import 'package:xperiencefx/core/utils/app_error.dart';
import 'package:xperiencefx/core/widgets/widgets.dart';
import 'package:xperiencefx/domain/models/models.dart';
import 'package:xperiencefx/domain/repositories/repositories.dart';
import 'package:xperiencefx/ui/features/referrals/referrals.dart';

class _MockReferralRepository extends Mock implements ReferralRepository {}

class _MockWithdrawalRepository extends Mock implements WithdrawalRepository {}

ReferralDashboardData _sampleDashboard({
  bool profitShareWindowOpen = false,
  List<ReferredUserSummary> referrals = const [],
}) {
  return ReferralDashboardData(
    referralCode: 'XFX7778889',
    referralLink: 'https://app.xperiencefx.com/r/XFX7778889',
    config: const ReferralConfigStatus(
      configured: true,
      enabled: true,
      directCommissionPercent: 10,
      profitSharePercent: 5,
      referralBaseUrl: 'https://app.xperiencefx.com',
    ),
    totalReferrals: referrals.length,
    activeReferrals:
        referrals.where((r) => r.subscriptionStatus == 'active').length,
    wallets: const ReferralWallets(
      directReferral: ReferralWalletBucket(
        availableNgn: 15000,
        availableUsd: 25,
        pendingWithdrawalsNgn: 0,
        pendingWithdrawalsUsd: 0,
        lifetimeEarnedNgn: 20000,
        lifetimeEarnedUsd: 25,
        totalWithdrawnNgn: 5000,
        totalWithdrawnUsd: 0,
      ),
      profitShare: ReferralWalletBucket(
        availableNgn: 8000,
        availableUsd: 12,
        pendingWithdrawalsNgn: 0,
        pendingWithdrawalsUsd: 0,
        lifetimeEarnedNgn: 8000,
        lifetimeEarnedUsd: 12,
        totalWithdrawnNgn: 0,
        totalWithdrawnUsd: 0,
      ),
    ),
    profitShareWithdrawalWindow: ReferralWindowStatus(
      isConfigured: true,
      isOpen: profitShareWindowOpen,
      businessTimezone: 'Africa/Lagos',
      openTimeLabel: '08:00',
      closeTimeLabel: '18:00',
      nextOpenAt: DateTime.utc(2026, 12, 5, 7, 0),
      message: profitShareWindowOpen
          ? 'Profit share withdrawals are open now (08:00–18:00 Africa/Lagos).'
          : 'Profit share withdrawals are available on Saturdays (08:00–18:00 Africa/Lagos).',
    ),
    referrals: referrals,
    nextReferralsCursor: null,
    directReferralTransactions: const [],
    profitShareTransactions: const [],
  );
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: child,
  );
}

void main() {
  late _MockReferralRepository referralRepo;
  late _MockWithdrawalRepository withdrawalRepo;

  setUp(() {
    referralRepo = _MockReferralRepository();
    withdrawalRepo = _MockWithdrawalRepository();
    when(() => withdrawalRepo.watchBankAccounts())
        .thenAnswer((_) => Stream.value(const <BankAccount>[]));
  });

  testWidgets('renders loading state while fetching dashboard', (tester) async {
    final completer = Completer<ReferralDashboardData>();
    when(() => referralRepo.getReferralDashboard())
        .thenAnswer((_) => completer.future);

    final vm = ReferralViewModel(
      referralRepository: referralRepo,
      withdrawalRepository: withdrawalRepo,
    );

    await tester.pumpWidget(_wrap(ReferralDashboardScreen(viewModel: vm)));
    await tester.pump();

    expect(find.text('Loading referral dashboard...'), findsOneWidget);

    completer.complete(_sampleDashboard());
    await tester.pumpAndSettle();
    vm.dispose();
  });

  testWidgets('renders error state with retry action on failure',
      (tester) async {
    when(() => referralRepo.getReferralDashboard()).thenThrow(
      const AppException(
        kind: AppErrorKind.network,
        message: 'Check your internet connection and try again.',
      ),
    );

    final vm = ReferralViewModel(
      referralRepository: referralRepo,
      withdrawalRepository: withdrawalRepo,
    );

    await tester.pumpWidget(_wrap(ReferralDashboardScreen(viewModel: vm)));
    await tester.pumpAndSettle();

    expect(find.text('Connection unavailable'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    vm.dispose();
  });

  testWidgets(
    'renders two separate wallets, enables Direct Referral withdraw, disables Profit Share withdraw outside Saturday, and shows empty referrals',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      when(() => referralRepo.getReferralDashboard())
          .thenAnswer((_) async => _sampleDashboard(profitShareWindowOpen: false));

      final vm = ReferralViewModel(
        referralRepository: referralRepo,
        withdrawalRepository: withdrawalRepo,
      );

      await tester.pumpWidget(_wrap(ReferralDashboardScreen(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Referral overview'), findsOneWidget);
      expect(find.text('XFX7778889'), findsOneWidget);
      expect(find.text('Direct Referral Wallet'), findsOneWidget);
      expect(find.text('Withdraw anytime'), findsOneWidget);
      expect(find.text('Profit Share Wallet'), findsOneWidget);
      expect(find.text('Saturdays only'), findsOneWidget);

      // Verify Withdraw buttons: first (Direct Referral) is enabled, second (Profit Share) is disabled
      final withdrawButtons = tester
          .widgetList<XfxButton>(find.widgetWithText(XfxButton, 'Withdraw'))
          .toList();
      expect(withdrawButtons.length, 2);
      expect(withdrawButtons[0].onPressed, isNotNull);
      expect(withdrawButtons[1].onPressed, isNull);

      expect(find.text('No referrals yet'), findsOneWidget);

      vm.dispose();
    },
  );
}
