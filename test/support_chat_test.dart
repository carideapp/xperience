import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:xperiencefx/core/theme/theme.dart';
import 'package:xperiencefx/domain/models/models.dart';
import 'package:xperiencefx/domain/repositories/repositories.dart';
import 'package:xperiencefx/ui/features/notifications_profile/notifications_profile.dart';

class _MockSupportRepository extends Mock implements SupportRepository {}

class _MockNotificationsActivityRepository extends Mock
    implements NotificationsActivityRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockPackageSubscriptionRepository extends Mock
    implements PackageSubscriptionRepository {}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: child,
  );
}

void main() {
  group('SupportConversation & SupportMessage models', () {
    test('SupportConversation.fromMap parses open and resolved records', () {
      final openConv = SupportConversation.fromMap('conv-1', {
        'userId': 'uid-1',
        'subject': '  Withdrawal delay  ',
        'category': 'Withdrawal',
        'reference': 'WD-1001',
        'status': 'open',
        'unreadByUserCount': 2,
        'lastMessagePreview': 'We are reviewing your payout now.',
        'lastMessageAt': '2026-12-02T10:30:00.000Z',
        'lastMessageSenderRole': 'admin',
        'createdAt': '2026-12-01T08:00:00.000Z',
        'updatedAt': '2026-12-02T10:30:00.000Z',
      });

      expect(openConv.id, 'conv-1');
      expect(openConv.userId, 'uid-1');
      expect(openConv.subject, 'Withdrawal delay');
      expect(openConv.category, 'Withdrawal');
      expect(openConv.reference, 'WD-1001');
      expect(openConv.status, 'open');
      expect(openConv.isOpen, isTrue);
      expect(openConv.isResolved, isFalse);
      expect(openConv.unreadByUserCount, 2);
      expect(openConv.hasUnread, isTrue);
      expect(openConv.lastMessageSenderRole, 'admin');
      expect(openConv.lastMessageAt, DateTime.utc(2026, 12, 2, 10, 30));

      final resolvedConv = SupportConversation.fromMap('conv-2', {
        'userId': 'uid-1',
        'subject': 'Subscription question',
        'category': '   ',
        'reference': null,
        'status': 'resolved',
        'unreadByUserCount': 0,
        'lastMessagePreview': 'Thank you, resolved.',
        'lastMessageAt': '2026-12-02T12:00:00.000Z',
        'lastMessageSenderRole': 'user',
        'createdAt': '2026-12-01T08:00:00.000Z',
        'updatedAt': '2026-12-02T12:00:00.000Z',
      });

      expect(resolvedConv.isResolved, isTrue);
      expect(resolvedConv.isOpen, isFalse);
      expect(resolvedConv.hasUnread, isFalse);
      expect(resolvedConv.category, isNull);
      expect(resolvedConv.reference, isNull);
      expect(resolvedConv.lastMessageSenderRole, 'user');
    });

    test('SupportMessage.fromMap parses user and admin messages', () {
      final userMsg = SupportMessage.fromMap('msg-1', {
        'senderId': 'uid-1',
        'senderRole': 'user',
        'senderName': 'Ada Okafor',
        'body': 'Hello support, please check my deposit.',
        'createdAt': '2026-12-02T09:00:00.000Z',
      });

      expect(userMsg.id, 'msg-1');
      expect(userMsg.isUser, isTrue);
      expect(userMsg.isAdmin, isFalse);
      expect(userMsg.senderName, 'Ada Okafor');
      expect(userMsg.body, 'Hello support, please check my deposit.');

      final adminMsg = SupportMessage.fromMap('msg-2', {
        'senderId': 'admin-1',
        'senderRole': 'admin',
        'senderName': 'XperienceFx Support',
        'body': 'We have located your deposit reference.',
        'createdAt': '2026-12-02T09:05:00.000Z',
      });

      expect(adminMsg.id, 'msg-2');
      expect(adminMsg.isAdmin, isTrue);
      expect(adminMsg.isUser, isFalse);
      expect(adminMsg.senderName, 'XperienceFx Support');
    });
  });

  group('PlatformConfig maintenance & support fields', () {
    test('parses maintenanceMode, maintenanceMessage, supportEmail, supportPhone',
        () {
      final config = PlatformConfig.fromMap({
        'paymentProviderConfigured': true,
        'ngnEnabled': true,
        'usdEnabled': true,
        'enabledPaymentMethods': ['card', 'bank_transfer'],
        'businessTimezone': 'Africa/Lagos',
        'maintenanceMode': true,
        'maintenanceMessage': 'Scheduled database upgrade until 04:00 WAT.',
        'supportEmail': 'support@xperiencefx.com',
        'supportPhone': '+2348000000000',
      });

      expect(config.paymentProviderConfigured, isTrue);
      expect(config.ngnEnabled, isTrue);
      expect(config.usdEnabled, isTrue);
      expect(config.enabledPaymentMethods, ['card', 'bank_transfer']);
      expect(config.businessTimezone, 'Africa/Lagos');
      expect(config.maintenanceMode, isTrue);
      expect(
        config.maintenanceMessage,
        'Scheduled database upgrade until 04:00 WAT.',
      );
      expect(config.supportEmail, 'support@xperiencefx.com');
      expect(config.supportPhone, '+2348000000000');
    });

    test('defaults maintenanceMode to false and normalizes blank strings to null',
        () {
      final config = PlatformConfig.fromMap({
        'paymentProviderConfigured': false,
        'ngnEnabled': false,
        'usdEnabled': false,
        'enabledPaymentMethods': const <String>[],
        'businessTimezone': 'Africa/Lagos',
        'maintenanceMessage': '   ',
        'supportEmail': '',
        'supportPhone': null,
      });

      expect(config.maintenanceMode, isFalse);
      expect(config.maintenanceMessage, isNull);
      expect(config.supportEmail, isNull);
      expect(config.supportPhone, isNull);
    });
  });

  group('SupportConversationsScreen widget tests', () {
    late _MockSupportRepository supportRepo;

    setUp(() {
      supportRepo = _MockSupportRepository();
    });

    testWidgets('renders honest empty state with New conversation action',
        (tester) async {
      when(() => supportRepo.watchConversations()).thenAnswer(
        (_) => Stream.value(const <SupportConversation>[]),
      );

      var newConversationTapped = false;
      await tester.pumpWidget(
        _wrap(
          SupportConversationsScreen(
            supportRepository: supportRepo,
            onNewConversation: () => newConversationTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No support conversations yet'), findsOneWidget);
      expect(find.text('New conversation'), findsOneWidget);

      await tester.tap(find.text('New conversation'));
      await tester.pump();
      expect(newConversationTapped, isTrue);
    });

    testWidgets(
        'renders loaded conversations with Open/Resolved status and unread badge',
        (tester) async {
      final now = DateTime.utc(2026, 12, 2, 14, 0);
      final conversations = [
        SupportConversation(
          id: 'conv-open',
          userId: 'uid-1',
          subject: 'Deposit confirmation',
          category: 'Deposits',
          status: 'open',
          unreadByUserCount: 2,
          lastMessagePreview: 'Our finance team has verified your receipt.',
          lastMessageAt: now,
          lastMessageSenderRole: 'admin',
          createdAt: now.subtract(const Duration(hours: 2)),
          updatedAt: now,
        ),
        SupportConversation(
          id: 'conv-resolved',
          userId: 'uid-1',
          subject: 'KYC document format',
          category: 'Security',
          status: 'resolved',
          unreadByUserCount: 0,
          lastMessagePreview: 'Your identity verification is complete.',
          lastMessageAt: now.subtract(const Duration(days: 1)),
          lastMessageSenderRole: 'admin',
          createdAt: now.subtract(const Duration(days: 2)),
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
      ];

      when(() => supportRepo.watchConversations()).thenAnswer(
        (_) => Stream.value(conversations),
      );

      await tester.pumpWidget(
        _wrap(
          SupportConversationsScreen(
            supportRepository: supportRepo,
            onNewConversation: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Deposit confirmation'), findsOneWidget);
      expect(
        find.text('Our finance team has verified your receipt.'),
        findsOneWidget,
      );
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('2 unread'), findsOneWidget);

      expect(find.text('KYC document format'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      expect(find.text('New conversation'), findsOneWidget);
    });
  });

  group('SupportChatScreen widget tests', () {
    late _MockSupportRepository supportRepo;

    setUp(() {
      supportRepo = _MockSupportRepository();
      when(() => supportRepo.markConversationRead(any()))
          .thenAnswer((_) async {});
    });

    testWidgets(
        'renders user and admin messages, marks read on open, and sends reply',
        (tester) async {
      final now = DateTime.utc(2026, 12, 2, 15, 0);
      final messages = [
        SupportMessage(
          id: 'm1',
          senderId: 'uid-1',
          senderRole: 'user',
          senderName: 'Ada Okafor',
          body: 'Hi team, when will my withdrawal settle?',
          createdAt: now.subtract(const Duration(minutes: 10)),
        ),
        SupportMessage(
          id: 'm2',
          senderId: 'admin-1',
          senderRole: 'admin',
          senderName: 'Support Desk',
          body: 'Your withdrawal has been approved and is processing.',
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
      ];

      when(() => supportRepo.watchMessages('conv-1')).thenAnswer(
        (_) => Stream.value(messages),
      );
      when(
        () => supportRepo.sendMessage(
          conversationId: 'conv-1',
          message: 'Thank you for the update!',
        ),
      ).thenAnswer((_) async => 'm3');

      final initialConv = SupportConversation(
        id: 'conv-1',
        userId: 'uid-1',
        subject: 'Withdrawal status',
        status: 'open',
        unreadByUserCount: 1,
        lastMessagePreview:
            'Your withdrawal has been approved and is processing.',
        lastMessageAt: now,
        lastMessageSenderRole: 'admin',
        createdAt: now.subtract(const Duration(hours: 1)),
        updatedAt: now,
      );

      await tester.pumpWidget(
        _wrap(
          SupportChatScreen(
            conversationId: 'conv-1',
            initialConversation: initialConv,
            supportRepository: supportRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Withdrawal status'), findsOneWidget);
      expect(
        find.text('Hi team, when will my withdrawal settle?'),
        findsOneWidget,
      );
      expect(find.text('Support Desk'), findsOneWidget);
      expect(
        find.text('Your withdrawal has been approved and is processing.'),
        findsOneWidget,
      );

      verify(() => supportRepo.markConversationRead('conv-1')).called(greaterThanOrEqualTo(1));

      await tester.enterText(
        find.byType(TextField),
        'Thank you for the update!',
      );
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      verify(
        () => supportRepo.sendMessage(
          conversationId: 'conv-1',
          message: 'Thank you for the update!',
        ),
      ).called(1);
    });
  });

  group('HelpAndSupportScreen integration with unread badge & PlatformConfig',
      () {
    testWidgets(
        'displays My support conversations unread badge and configured contact channels',
        (tester) async {
      final notificationsRepo = _MockNotificationsActivityRepository();
      final userRepo = _MockUserRepository();
      final authRepo = _MockAuthRepository();
      final supportRepo = _MockSupportRepository();
      final packageRepo = _MockPackageSubscriptionRepository();

      when(() => notificationsRepo.watchNotifications())
          .thenAnswer((_) => Stream.value(const <NotificationItem>[]));
      when(() => notificationsRepo.watchActivityFeed())
          .thenAnswer((_) => Stream.value(const <ActivityItem>[]));
      when(() => userRepo.watchProfile())
          .thenAnswer((_) => Stream.value(null));
      when(() => supportRepo.watchConversations()).thenAnswer(
        (_) => Stream.value([
          SupportConversation(
            id: 'conv-99',
            userId: 'uid-1',
            subject: 'Account help',
            status: 'open',
            unreadByUserCount: 3,
            lastMessagePreview: 'Please confirm your details.',
            lastMessageAt: DateTime.utc(2026, 12, 2, 16, 0),
            lastMessageSenderRole: 'admin',
            createdAt: DateTime.utc(2026, 12, 2, 15, 0),
            updatedAt: DateTime.utc(2026, 12, 2, 16, 0),
          ),
        ]),
      );
      when(() => packageRepo.watchPlatformConfig()).thenAnswer(
        (_) => Stream.value(
          const PlatformConfig(
            paymentProviderConfigured: true,
            ngnEnabled: true,
            usdEnabled: true,
            enabledPaymentMethods: ['card'],
            businessTimezone: 'Africa/Lagos',
            maintenanceMode: false,
            supportEmail: 'help@xperiencefx.com',
            supportPhone: '+2348012345678',
          ),
        ),
      );

      final vm = NotificationsProfileViewModel(
        notificationsRepository: notificationsRepo,
        userRepository: userRepo,
        authRepository: authRepo,
        supportRepository: supportRepo,
        packageSubscriptionRepository: packageRepo,
      )..startListening();

      await tester.pumpWidget(
        _wrap(
          HelpAndSupportScreen(
            viewModel: vm,
            supportRepository: supportRepo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My support conversations'), findsOneWidget);
      expect(find.text('3 unread'), findsOneWidget);
      expect(find.text('Direct support channels'), findsOneWidget);
      expect(find.text('help@xperiencefx.com'), findsOneWidget);
      expect(find.text('+2348012345678'), findsOneWidget);

      vm.dispose();
    });
  });
}
