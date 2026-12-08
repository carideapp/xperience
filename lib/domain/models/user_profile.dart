import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.country,
    this.address,
    required this.emailVerified,
    required this.phoneVerified,
    required this.kycStatus,
    required this.accountStatus,
    required this.createdAt,
    this.preferredLanguage = 'en',
    this.notificationPreferences = const NotificationPreferences(),
    this.referralCode,
    this.referredBy,
    this.referredByCode,
    this.referredAt,
  });

  final String uid;
  final String firstName;
  final String lastName;
  final String email;
  final String phoneNumber;
  final String country;
  final String? address;
  final bool emailVerified;
  final bool phoneVerified;
  final String kycStatus; // not_started, pending, under_review, verified, rejected, expired
  final String accountStatus; // active, suspended, closure_pending
  final DateTime createdAt;
  final String preferredLanguage;
  final NotificationPreferences notificationPreferences;
  final String? referralCode;
  final String? referredBy;
  final String? referredByCode;
  final DateTime? referredAt;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0].toUpperCase() : '';
    final l = lastName.isNotEmpty ? lastName[0].toUpperCase() : '';
    return '$f$l'.isEmpty ? 'U' : '$f$l';
  }

  @override
  List<Object?> get props => [
        uid,
        firstName,
        lastName,
        email,
        phoneNumber,
        country,
        address,
        emailVerified,
        phoneVerified,
        kycStatus,
        accountStatus,
        createdAt,
        preferredLanguage,
        notificationPreferences,
        referralCode,
        referredBy,
        referredByCode,
        referredAt,
      ];
}

class NotificationPreferences extends Equatable {
  const NotificationPreferences({
    this.pushEnabled = true,
    this.emailEnabled = true,
    this.performanceAlerts = true,
    this.marketingEnabled = false,
  });

  final bool pushEnabled;
  final bool emailEnabled;
  final bool performanceAlerts;
  final bool marketingEnabled;

  @override
  List<Object?> get props => [
        pushEnabled,
        emailEnabled,
        performanceAlerts,
        marketingEnabled,
      ];
}
