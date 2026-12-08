import 'package:equatable/equatable.dart';

enum NotificationCategory {
  financial,
  investment,
  security,
  subscription,
}

class NotificationItem extends Equatable {
  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.isRead,
    required this.createdAt,
    this.relatedRoute,
    this.relatedId,
  });

  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final bool isRead;
  final DateTime createdAt;
  final String? relatedRoute;
  final String? relatedId;

  @override
  List<Object?> get props => [
        id,
        title,
        body,
        category,
        isRead,
        createdAt,
        relatedRoute,
        relatedId,
      ];
}

class ActivityItem extends Equatable {
  const ActivityItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.createdAt,
    this.amountLabel,
    this.relatedId,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category; // subscription, deposit, investment, performance, withdrawal, security
  final DateTime createdAt;
  final String? amountLabel;
  final String? relatedId;

  @override
  List<Object?> get props => [
        id,
        title,
        subtitle,
        category,
        createdAt,
        amountLabel,
        relatedId,
      ];
}

class SecurityOverview extends Equatable {
  const SecurityOverview({
    required this.mfaEnabled,
    required this.passkeyCount,
    required this.unusedRecoveryCodesCount,
    required this.transactionPinEnabled,
    required this.activeSessionsCount,
    required this.trustedDevicesCount,
    this.lastPasswordChangedAt,
  });

  final bool mfaEnabled;
  final int passkeyCount;
  final int unusedRecoveryCodesCount;
  final bool transactionPinEnabled;
  final int activeSessionsCount;
  final int trustedDevicesCount;
  final DateTime? lastPasswordChangedAt;

  @override
  List<Object?> get props => [
        mfaEnabled,
        passkeyCount,
        unusedRecoveryCodesCount,
        transactionPinEnabled,
        activeSessionsCount,
        trustedDevicesCount,
        lastPasswordChangedAt,
      ];
}

class ActiveSession extends Equatable {
  const ActiveSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.lastActiveAt,
    required this.isCurrent,
    this.ipAddressMasked,
    this.location,
  });

  final String id;
  final String deviceName;
  final String platform;
  final DateTime lastActiveAt;
  final bool isCurrent;
  final String? ipAddressMasked;
  final String? location;

  @override
  List<Object?> get props => [
        id,
        deviceName,
        platform,
        lastActiveAt,
        isCurrent,
        ipAddressMasked,
        location,
      ];
}

class SecurityEvent extends Equatable {
  const SecurityEvent({
    required this.id,
    required this.eventType,
    required this.description,
    required this.createdAt,
    this.deviceName,
    this.location,
  });

  final String id;
  final String eventType;
  final String description;
  final DateTime createdAt;
  final String? deviceName;
  final String? location;

  @override
  List<Object?> get props => [
        id,
        eventType,
        description,
        createdAt,
        deviceName,
        location,
      ];
}

class KycRecord extends Equatable {
  const KycRecord({
    required this.status,
    this.documentType,
    this.submittedAt,
    this.reviewedAt,
    this.rejectionReason,
  });

  final String status; // not_started, pending, under_review, verified, rejected, expired
  final String? documentType;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String? rejectionReason;

  @override
  List<Object?> get props => [
        status,
        documentType,
        submittedAt,
        reviewedAt,
        rejectionReason,
      ];
}

class PlatformConfig extends Equatable {
  const PlatformConfig({
    required this.paymentProviderConfigured,
    required this.ngnEnabled,
    required this.usdEnabled,
    required this.enabledPaymentMethods,
    required this.businessTimezone,
    this.maintenanceMode = false,
    this.maintenanceMessage,
    this.supportEmail,
    this.supportPhone,
  });

  factory PlatformConfig.fromMap(Map<String, dynamic> data) {
    final methodsRaw = data['enabledPaymentMethods'];
    final rawMaintenanceMessage =
        (data['maintenanceMessage'] as String?)?.trim();
    final rawSupportEmail = (data['supportEmail'] as String?)?.trim();
    final rawSupportPhone = (data['supportPhone'] as String?)?.trim();

    return PlatformConfig(
      paymentProviderConfigured:
          data['paymentProviderConfigured'] as bool? ?? false,
      ngnEnabled: data['ngnEnabled'] as bool? ?? false,
      usdEnabled: data['usdEnabled'] as bool? ?? false,
      enabledPaymentMethods: methodsRaw is List
          ? methodsRaw.map((e) => e.toString()).toList()
          : const [],
      businessTimezone:
          data['businessTimezone'] as String? ?? 'Africa/Lagos',
      maintenanceMode: data['maintenanceMode'] as bool? ?? false,
      maintenanceMessage:
          (rawMaintenanceMessage == null || rawMaintenanceMessage.isEmpty)
              ? null
              : rawMaintenanceMessage,
      supportEmail: (rawSupportEmail == null || rawSupportEmail.isEmpty)
          ? null
          : rawSupportEmail,
      supportPhone: (rawSupportPhone == null || rawSupportPhone.isEmpty)
          ? null
          : rawSupportPhone,
    );
  }

  final bool paymentProviderConfigured;
  final bool ngnEnabled;
  final bool usdEnabled;
  final List<String> enabledPaymentMethods;
  final String businessTimezone;
  final bool maintenanceMode;
  final String? maintenanceMessage;
  final String? supportEmail;
  final String? supportPhone;

  @override
  List<Object?> get props => [
        paymentProviderConfigured,
        ngnEnabled,
        usdEnabled,
        enabledPaymentMethods,
        businessTimezone,
        maintenanceMode,
        maintenanceMessage,
        supportEmail,
        supportPhone,
      ];
}
