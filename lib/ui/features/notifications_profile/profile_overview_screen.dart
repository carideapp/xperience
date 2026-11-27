import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../domain/models/models.dart';
import 'account_settings_screens.dart';
import 'notifications_profile_view_model.dart';
import 'personal_info_screens.dart';

class ProfileOverviewScreen extends StatelessWidget {
  const ProfileOverviewScreen({
    super.key,
    required this.viewModel,
    this.onOpenSecurityCentre,
    this.onOpenKyc,
    this.onOpenBankAccounts,
    this.onSignedOut,
  });

  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenSecurityCentre;
  final VoidCallback? onOpenKyc;
  final VoidCallback? onOpenBankAccounts;
  final VoidCallback? onSignedOut;

  (String label, XfxBadgeTone tone) _kycBadge(String status) {
    return switch (status.toLowerCase()) {
      'verified' => ('Verified', XfxBadgeTone.success),
      'pending' || 'under_review' => ('Under review', XfxBadgeTone.warning),
      'rejected' || 'expired' => ('Action needed', XfxBadgeTone.error),
      _ => ('Not started', XfxBadgeTone.neutral),
    };
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final vm = viewModel;
        final profile = vm.profile;

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: RefreshIndicator(
            color: context.colors.primary,
            onRefresh: () async => vm.refreshProfile(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                Text('Your profile', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Manage your details and account preferences.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (vm.profileLoading)
                  const XfxStateView(
                    kind: XfxStateKind.loading,
                    message: 'Loading your profile...',
                  )
                else if (vm.profileError != null)
                  XfxStateView.fromException(
                    vm.profileError!,
                    onRetry: vm.refreshProfile,
                  )
                else if (profile == null)
                  const XfxStateView(
                    kind: XfxStateKind.unavailable,
                    title: 'Profile unavailable',
                    message:
                        'Unable to retrieve your account information. Please try again.',
                  )
                else
                  _ProfileBody(
                    profile: profile,
                    kycBadge: _kycBadge(profile.kycStatus),
                    viewModel: vm,
                    onOpenSecurityCentre: onOpenSecurityCentre,
                    onOpenKyc: onOpenKyc,
                    onOpenBankAccounts: onOpenBankAccounts,
                    onSignedOut: onSignedOut,
                  ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.kycBadge,
    required this.viewModel,
    this.onOpenSecurityCentre,
    this.onOpenKyc,
    this.onOpenBankAccounts,
    this.onSignedOut,
  });

  final UserProfile profile;
  final (String, XfxBadgeTone) kycBadge;
  final NotificationsProfileViewModel viewModel;
  final VoidCallback? onOpenSecurityCentre;
  final VoidCallback? onOpenKyc;
  final VoidCallback? onOpenBankAccounts;
  final VoidCallback? onSignedOut;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        XfxCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.fullName.isEmpty ? 'Account holder' : profile.fullName,
                style: typography.sectionTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(profile.email, style: typography.bodyMuted),
              if (profile.phoneNumber.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(profile.phoneNumber, style: typography.bodyMuted),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        XfxKeyValueRow(
          label: 'Account ID',
          value: profile.uid,
        ),
        XfxNavRow(
          title: 'Identity verification',
          subtitle: kycBadge.$1,
          trailing: XfxStatusBadge(label: kycBadge.$1, tone: kycBadge.$2),
          onTap: onOpenKyc,
        ),
        XfxKeyValueRow(
          label: 'Member since',
          value: AppFormatters.formatDate(profile.createdAt),
        ),
        XfxNavRow(
          title: 'Personal information',
          subtitle: 'Contact details and address',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PersonalInformationScreen(viewModel: viewModel),
            ),
          ),
        ),
        if (onOpenSecurityCentre != null)
          XfxNavRow(
            title: 'Security Centre',
            subtitle: 'Passkeys, MFA and trusted devices',
            onTap: onOpenSecurityCentre,
          ),
        if (onOpenBankAccounts != null)
          XfxNavRow(
            title: 'Bank accounts',
            subtitle: 'Linked payout accounts',
            onTap: onOpenBankAccounts,
          ),
        XfxNavRow(
          title: 'Account settings',
          subtitle: 'Preferences, privacy and support',
          showDivider: false,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AccountSettingsScreen(
                viewModel: viewModel,
                onSignedOut: onSignedOut,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        XfxButton(
          label: 'Edit personal information',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EditProfileScreen(viewModel: viewModel),
            ),
          ),
        ),
      ],
    );
  }
}
