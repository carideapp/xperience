import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xperiencefx/core/theme/theme.dart';
import 'package:xperiencefx/domain/models/models.dart';
import 'package:xperiencefx/domain/repositories/repositories.dart';
import 'package:xperiencefx/ui/features/wallet_payments/wallet_payments.dart';

class _MockWalletRepository extends Mock implements WalletRepository {}

class _MockPackageRepository extends Mock
    implements PackageSubscriptionRepository {}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: child,
  );
}

const _configuredNgnPlatform = PlatformConfig(
  paymentProviderConfigured: true,
  ngnEnabled: true,
  usdEnabled: false,
  enabledPaymentMethods: ['virtual_account'],
  businessTimezone: 'Africa/Lagos',
);

const _unconfiguredPlatform = PlatformConfig(
  paymentProviderConfigured: false,
  ngnEnabled: false,
  usdEnabled: false,
  enabledPaymentMethods: [],
  businessTimezone: 'Africa/Lagos',
);

final _sampleVirtualAccount = VirtualAccount(
  userId: 'user_123',
  accountNumber: '0123456789',
  accountName: 'XFX / Ada Lovelace',
  bankName: 'Wema Bank',
  bankCode: '035',
  currency: 'NGN',
  accountType: 'static',
  status: 'active',
  reference: 'VA_REF_001',
  createdAt: DateTime.utc(2026, 12, 8, 6, 0),
);

void main() {
  group('VirtualAccount model', () {
    test('parses Firestore Timestamp and ISO-8601 String for createdAt', () {
      final ts = Timestamp.fromDate(DateTime.utc(2026, 12, 8, 10, 30));
      final fromTimestamp = VirtualAccount.fromMap(
        {
          'accountNumber': '9012345678',
          'accountName': 'XFX / Test Investor',
          'bankName': 'Providus Bank',
          'bankCode': '101',
          'status': 'active',
          'reference': 'REF_TS',
          'createdAt': ts,
        },
        fallbackUserId: 'uid_fallback',
      );

      expect(fromTimestamp.userId, 'uid_fallback');
      expect(fromTimestamp.currency, 'NGN');
      expect(fromTimestamp.accountType, 'static');
      expect(fromTimestamp.createdAt?.toUtc(), DateTime.utc(2026, 12, 8, 10, 30));
      expect(fromTimestamp.isActive, isTrue);

      final fromIso = VirtualAccount.fromMap({
        'userId': 'uid_explicit',
        'accountNumber': '9012345678',
        'accountName': 'XFX / Test Investor',
        'bankName': 'Providus Bank',
        'status': 'ACTIVE',
        'reference': 'REF_ISO',
        'createdAt': '2026-12-08T10:30:00.000Z',
      });

      expect(fromIso.userId, 'uid_explicit');
      expect(fromIso.createdAt, DateTime.utc(2026, 12, 8, 10, 30));
      expect(fromIso.isActive, isTrue);
    });

    test('parses flwReference from Firestore documents when reference is absent',
        () {
      final fromFirestoreDoc = VirtualAccount.fromMap(
        {
          'accountNumber': '0123456789',
          'accountName': 'XFX / Ada Lovelace',
          'bankName': 'Wema Bank',
          'bankCode': '035',
          'currency': 'NGN',
          'accountType': 'static',
          'status': 'active',
          'flwReference': 'FLW_VA_REF_999',
        },
        fallbackUserId: 'uid_firestore',
      );

      expect(fromFirestoreDoc.reference, 'FLW_VA_REF_999');
      expect(fromFirestoreDoc.userId, 'uid_firestore');
      expect(fromFirestoreDoc.isActive, isTrue);
    });

    test('isActive is false when status is inactive or accountNumber is empty',
        () {
      final inactive = VirtualAccount.fromMap({
        'userId': 'u1',
        'accountNumber': '0123456789',
        'accountName': 'Test',
        'bankName': 'Bank',
        'status': 'inactive',
        'reference': 'R1',
      });
      final emptyNumber = VirtualAccount.fromMap({
        'userId': 'u1',
        'accountNumber': '   ',
        'accountName': 'Test',
        'bankName': 'Bank',
        'status': 'active',
        'reference': 'R2',
      });

      expect(inactive.isActive, isFalse);
      expect(emptyNumber.isActive, isFalse);
    });
  });

  group('WalletTransactionLabels', () {
    test('formats virtual_account payment method label', () {
      expect(
        WalletTransactionLabels.paymentMethodLabel('virtual_account'),
        'Virtual account',
      );
      expect(
        WalletTransactionLabels.paymentMethodLabel('virtual account'),
        'Virtual account',
      );
    });
  });

  group('NgnVirtualAccountScreen', () {
    late _MockWalletRepository walletRepo;
    late _MockPackageRepository packageRepo;

    setUp(() {
      walletRepo = _MockWalletRepository();
      packageRepo = _MockPackageRepository();

      when(() => walletRepo.watchWalletSummary())
          .thenAnswer((_) => Stream.value(null));
      when(() => walletRepo.watchTransactions())
          .thenAnswer((_) => Stream.value(const <WalletTransaction>[]));
    });

    WalletViewModel buildVm({
      required PlatformConfig config,
      VirtualAccount? initialAccount,
    }) {
      when(() => walletRepo.watchVirtualAccount())
          .thenAnswer((_) => Stream.value(initialAccount));
      when(() => packageRepo.watchPlatformConfig())
          .thenAnswer((_) => Stream.value(config));
      when(() => packageRepo.getPlatformConfig())
          .thenAnswer((_) async => config);

      return WalletViewModel(
        walletRepository: walletRepo,
        packageRepository: packageRepo,
      );
    }

    testWidgets('shows unavailable state when payment provider is unconfigured',
        (tester) async {
      final vm = buildVm(config: _unconfiguredPlatform, initialAccount: null);
      addTearDown(vm.dispose);

      await tester.pumpWidget(_wrap(NgnVirtualAccountScreen(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(
        find.text('Payment service is not configured yet'),
        findsOneWidget,
      );
      expect(find.text('Generate Virtual Account'), findsNothing);
    });

    testWidgets(
        'validates 11-digit BVN and generates virtual account when not generated',
        (tester) async {
      final vm = buildVm(config: _configuredNgnPlatform, initialAccount: null);
      addTearDown(vm.dispose);

      when(() => walletRepo.generateVirtualAccount(bvn: '12345678901'))
          .thenAnswer((_) async => _sampleVirtualAccount);

      await tester.pumpWidget(_wrap(NgnVirtualAccountScreen(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Generate Virtual Account'), findsOneWidget);

      // Submit with invalid (short) BVN.
      await tester.enterText(find.byType(TextFormField), '12345');
      await tester.ensureVisible(find.text('Generate Virtual Account'));
      await tester.tap(find.text('Generate Virtual Account'));
      await tester.pumpAndSettle();

      expect(find.text('BVN must be exactly 11 digits.'), findsOneWidget);
      verifyNever(() => walletRepo.generateVirtualAccount(bvn: any(named: 'bvn')));

      // Submit valid 11-digit BVN.
      await tester.enterText(find.byType(TextFormField), '12345678901');
      await tester.ensureVisible(find.text('Generate Virtual Account'));
      await tester.tap(find.text('Generate Virtual Account'));
      await tester.pumpAndSettle();

      verify(() => walletRepo.generateVirtualAccount(bvn: '12345678901'))
          .called(1);
      expect(find.text('0123456789'), findsAtLeastNWidgets(1));
      expect(find.text('Wema Bank'), findsOneWidget);
      expect(find.text('XFX / Ada Lovelace'), findsOneWidget);
    });

    testWidgets(
        'displays active virtual account details and copies account number',
        (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          copiedText = args?['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final vm = buildVm(
        config: _configuredNgnPlatform,
        initialAccount: _sampleVirtualAccount,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(_wrap(NgnVirtualAccountScreen(viewModel: vm)));
      await tester.pumpAndSettle();

      expect(find.text('Personal NGN Virtual Account'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Wema Bank'), findsOneWidget);
      expect(find.text('XFX / Ada Lovelace'), findsOneWidget);
      expect(find.text('0123456789'), findsAtLeastNWidgets(1));
      expect(find.text('Copy account number'), findsOneWidget);

      await tester.ensureVisible(find.text('Copy account number'));
      await tester.tap(find.text('Copy account number'));
      await tester.pump();

      expect(copiedText, '0123456789');
      expect(find.text('Account number copied'), findsOneWidget);

      // Flush the 2-second copy feedback timer before test teardown.
      await tester.pump(const Duration(seconds: 3));
    });
  });

  group('BankTransferInstructions model', () {
    test('parses dynamic bank transfer payload including expiresAt', () {
      final parsed = BankTransferInstructions.fromMap({
        'accountNumber': '9988776655',
        'accountName': 'XperienceFX FLW',
        'bankName': 'Wema Bank',
        'amount': 25000,
        'currency': 'NGN',
        'reference': 'DEP_BT_001',
        'expiresAt': '2026-12-08T12:00:00.000Z',
      });

      expect(parsed.accountNumber, '9988776655');
      expect(parsed.accountName, 'XperienceFX FLW');
      expect(parsed.bankName, 'Wema Bank');
      expect(parsed.amount, 25000.0);
      expect(parsed.currency, 'NGN');
      expect(parsed.reference, 'DEP_BT_001');
      expect(parsed.expiresAt, DateTime.utc(2026, 12, 8, 12, 0));
    });
  });

  group('showNgnDepositMethodSheet', () {
    testWidgets(
        'renders Virtual Account and Bank Transfer options with no Card option',
        (tester) async {
      NgnDepositOption? picked;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    picked = await showNgnDepositMethodSheet(
                      context,
                      hasVirtualAccount: false,
                    );
                  },
                  child: const Text('Open NGN methods'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open NGN methods'));
      await tester.pumpAndSettle();

      expect(find.text('Choose NGN deposit method'), findsOneWidget);
      expect(find.text('Virtual Account'), findsOneWidget);
      expect(
        find.text('Generate a permanent personal NGN account (requires BVN)'),
        findsOneWidget,
      );
      expect(find.text('Bank Transfer'), findsOneWidget);
      expect(
        find.text(
          'Get a one-time bank account for this deposit (no BVN required)',
        ),
        findsOneWidget,
      );
      expect(find.text('Card'), findsNothing);

      await tester.tap(find.text('Bank Transfer'));
      await tester.pumpAndSettle();

      expect(picked, NgnDepositOption.bankTransfer);
    });
  });

  group('NgnBankTransferScreen', () {
    late _MockWalletRepository walletRepo;
    late _MockPackageRepository packageRepo;

    setUp(() {
      walletRepo = _MockWalletRepository();
      packageRepo = _MockPackageRepository();

      when(() => walletRepo.watchWalletSummary())
          .thenAnswer((_) => Stream.value(null));
      when(() => walletRepo.watchTransactions())
          .thenAnswer((_) => Stream.value(const <WalletTransaction>[]));
      when(() => walletRepo.watchVirtualAccount())
          .thenAnswer((_) => Stream.value(null));
      when(() => packageRepo.watchPlatformConfig())
          .thenAnswer((_) => Stream.value(_configuredNgnPlatform));
      when(() => packageRepo.getPlatformConfig())
          .thenAnswer((_) async => _configuredNgnPlatform);
    });

    testWidgets(
        'displays transfer details, copies account number, and verifies transfer',
        (tester) async {
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>?;
          copiedText = args?['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final instructions = BankTransferInstructions(
        accountNumber: '8877665544',
        accountName: 'XperienceFX Dynamic',
        bankName: 'Wema Bank',
        amount: 50000,
        currency: 'NGN',
        reference: 'DEP_NGN_777',
        expiresAt: DateTime.utc(2026, 12, 8, 15, 30),
      );

      final confirmedTx = WalletTransaction(
        id: 'DEP_NGN_777',
        userId: 'user_123',
        reference: 'DEP_NGN_777',
        type: TransactionType.deposit,
        currency: AppCurrency.ngn,
        amount: 50000,
        status: TransactionStatus.successful,
        createdAt: DateTime.utc(2026, 12, 8, 14, 45),
        description: 'NGN bank transfer deposit',
        paymentProvider: 'flutterwave',
        paymentMethod: 'bank_transfer',
      );

      when(() => walletRepo.verifyDeposit('DEP_NGN_777'))
          .thenAnswer((_) async => confirmedTx);

      final vm = WalletViewModel(
        walletRepository: walletRepo,
        packageRepository: packageRepo,
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        _wrap(
          NgnBankTransferScreen(
            viewModel: vm,
            instructions: instructions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bank transfer'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('₦50,000.00'), findsAtLeastNWidgets(1));
      expect(find.text('8877665544'), findsAtLeastNWidgets(1));
      expect(find.text('Wema Bank'), findsOneWidget);
      expect(find.text('XperienceFX Dynamic'), findsOneWidget);
      expect(find.text('DEP_NGN_777'), findsOneWidget);

      // Copy account number
      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(copiedText, '8877665544');
      expect(find.text('Copied'), findsOneWidget);

      // Verify transfer
      await tester.ensureVisible(find.text('I have made the transfer'));
      await tester.tap(find.text('I have made the transfer'));
      await tester.pumpAndSettle();

      verify(() => walletRepo.verifyDeposit('DEP_NGN_777')).called(1);
      expect(find.text('Successful'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      // Flush the 2-second copy feedback timer before teardown.
      await tester.pump(const Duration(seconds: 3));
    });
  });
}
