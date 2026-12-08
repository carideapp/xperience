import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xperiencefx/core/theme/theme.dart';
import 'package:xperiencefx/domain/models/models.dart';
import 'package:xperiencefx/domain/repositories/repositories.dart';
import 'package:xperiencefx/ui/features/packages_subscriptions/packages_subscriptions.dart';

class _MockPackageSubscriptionRepository extends Mock
    implements PackageSubscriptionRepository {}

class _MockWalletRepository extends Mock implements WalletRepository {}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: child,
  );
}

const _smartPackage = PackageConfig(
  id: 'xfx_smart',
  name: 'XFX SMART',
  description: 'Managed strategy access',
  subscriptionPriceNgn: 25000,
  subscriptionPriceUsd: 25,
  validityMonths: 6,
  indicativeMonthlyReturnMin: 5,
  indicativeMonthlyReturnMax: 10,
  riskClassification: 'Moderate',
  tradingApproach: 'Systematic FX',
  availableDurationsMonths: [1, 3, 6],
  isAvailable: true,
);

const _unconfiguredProviderPlatform = PlatformConfig(
  paymentProviderConfigured: false,
  ngnEnabled: true,
  usdEnabled: true,
  enabledPaymentMethods: ['bank_transfer', 'card'],
  businessTimezone: 'Africa/Lagos',
);

WalletSummary _walletWithBalance({
  required double availableNgn,
  double availableUsd = 0,
}) {
  return WalletSummary(
    userId: 'user_1',
    availableNgn: availableNgn,
    availableUsd: availableUsd,
    allocatedCapitalNgn: 0,
    allocatedCapitalUsd: 0,
    currentEquityNgn: availableNgn,
    currentEquityUsd: availableUsd,
    reportedProfitLossNgn: 0,
    reportedProfitLossUsd: 0,
    eligibleProfitNgn: 0,
    eligibleProfitUsd: 0,
    pendingDepositsNgn: 0,
    pendingDepositsUsd: 0,
    pendingWithdrawalsNgn: 0,
    pendingWithdrawalsUsd: 0,
  );
}

void main() {
  late _MockPackageSubscriptionRepository pkgRepo;
  late _MockWalletRepository walletRepo;

  setUpAll(() {
    registerFallbackValue(AppCurrency.ngn);
  });

  setUp(() {
    pkgRepo = _MockPackageSubscriptionRepository();
    walletRepo = _MockWalletRepository();

    when(() => pkgRepo.watchPackages())
        .thenAnswer((_) => Stream.value(const [_smartPackage]));
    when(() => pkgRepo.watchActiveSubscription())
        .thenAnswer((_) => Stream.value(null));
    when(() => pkgRepo.watchSubscriptionHistory())
        .thenAnswer((_) => Stream.value(const <SubscriptionRecord>[]));
    when(() => pkgRepo.getPlatformConfig())
        .thenAnswer((_) async => _unconfiguredProviderPlatform);
  });

  PackagesSubscriptionsViewModel buildVm({required double availableNgn}) {
    when(() => walletRepo.watchWalletSummary()).thenAnswer(
      (_) => Stream.value(_walletWithBalance(availableNgn: availableNgn)),
    );
    final vm = PackagesSubscriptionsViewModel(
      repository: pkgRepo,
      walletRepository: walletRepo,
    );
    vm.startCheckout(_smartPackage);
    return vm;
  }

  testWidgets(
      'displays Wallet balance and Pay from wallet with no card or bank transfer picker',
      (tester) async {
    final vm = buildVm(availableNgn: 40000);
    addTearDown(vm.dispose);

    await tester.pumpWidget(_wrap(SubscriptionCheckoutScreen(viewModel: vm)));
    await tester.pumpAndSettle();

    expect(find.text('Wallet balance'), findsOneWidget);
    expect(find.text('Available: ₦40,000.00'), findsOneWidget);
    expect(find.text('Payment service is not configured yet.'), findsNothing);
    expect(find.text('Debit / Credit card'), findsNothing);
    expect(find.text('Bank transfer'), findsNothing);

    // Tapping Wallet balance row does not open a payment method picker.
    await tester.tap(find.text('Wallet balance'));
    await tester.pumpAndSettle();
    expect(find.text('Select payment method'), findsNothing);

    // Scroll to CTA button in ListView and verify label.
    await tester.scrollUntilVisible(find.text('Pay from wallet'), 200);
    expect(find.text('Pay from wallet'), findsOneWidget);
  });

  testWidgets(
      'opens Insufficient wallet balance bottom sheet and invokes onViewWallet',
      (tester) async {
    final vm = buildVm(availableNgn: 10000);
    addTearDown(vm.dispose);

    bool navigatedToWallet = false;

    await tester.pumpWidget(
      _wrap(
        SubscriptionCheckoutScreen(
          viewModel: vm,
          onViewWallet: () => navigatedToWallet = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Accept terms & tap Pay from wallet.
    await tester.scrollUntilVisible(find.byType(Checkbox), 200);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Pay from wallet'), 200);
    await tester.tap(find.text('Pay from wallet'));
    await tester.pumpAndSettle();

    expect(find.text('Insufficient wallet balance'), findsOneWidget);
    expect(find.text('Required amount'), findsOneWidget);
    expect(find.text('Available wallet balance'), findsOneWidget);
    expect(find.text('Amount needed'), findsOneWidget);
    expect(find.text('₦15,000.00'), findsOneWidget);

    verifyNever(
      () => pkgRepo.initiateSubscriptionPayment(
        packageId: any(named: 'packageId'),
        currency: any(named: 'currency'),
        paymentMethod: any(named: 'paymentMethod'),
      ),
    );

    await tester.tap(find.text('Go to Wallet & Deposit'));
    await tester.pumpAndSettle();

    expect(navigatedToWallet, isTrue);
  });

  testWidgets(
      'calls initiateSubscriptionPayment with wallet and transitions to successful',
      (tester) async {
    final vm = buildVm(availableNgn: 50000);
    addTearDown(vm.dispose);

    final activatedSub = SubscriptionRecord(
      id: 'SUB_WALLET_001',
      userId: 'user_1',
      packageId: 'xfx_smart',
      packageName: 'XFX SMART',
      pricePaid: 25000,
      currency: AppCurrency.ngn,
      validityMonths: 6,
      startDate: DateTime.utc(2026, 12, 8),
      expiryDate: DateTime.utc(2027, 6, 8),
      status: SubscriptionStatus.active,
      paymentReference: 'SUB_WALLET_001',
    );

    when(
      () => pkgRepo.initiateSubscriptionPayment(
        packageId: 'xfx_smart',
        currency: AppCurrency.ngn,
        paymentMethod: 'wallet',
      ),
    ).thenAnswer(
      (_) async => SubscriptionPaymentResult(
        reference: 'SUB_WALLET_001',
        paymentUrl: '',
        subscription: activatedSub,
      ),
    );

    await tester.pumpWidget(_wrap(SubscriptionCheckoutScreen(viewModel: vm)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(Checkbox), 200);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Pay from wallet'), 200);
    await tester.tap(find.text('Pay from wallet'));
    await tester.pumpAndSettle();

    verify(
      () => pkgRepo.initiateSubscriptionPayment(
        packageId: 'xfx_smart',
        currency: AppCurrency.ngn,
        paymentMethod: 'wallet',
      ),
    ).called(1);
    expect(vm.paymentStep, SubscriptionPaymentStep.successful);
    expect(vm.verifiedSubscription, activatedSub);
  });
}
