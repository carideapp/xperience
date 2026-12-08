import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import 'notifications_profile_view_model.dart';

String _maskPhone(String phone) {
  final trimmed = phone.trim();
  if (trimmed.length <= 4) return trimmed;
  final tail = trimmed.substring(trimmed.length - 4);
  final prefix = trimmed.startsWith('+') ? trimmed.substring(0, 4) : '';
  return '$prefix ••• ••• $tail';
}

const List<String> _supportedCountries = [
  'Nigeria',
  'Ghana',
  'Kenya',
  'South Africa',
  'United Kingdom',
  'United States',
];

const List<({String name, String dialCode})> _countryDialCodes = [
  (name: 'Nigeria', dialCode: '+234'),
  (name: 'Ghana', dialCode: '+233'),
  (name: 'Kenya', dialCode: '+254'),
  (name: 'South Africa', dialCode: '+27'),
  (name: 'United Kingdom', dialCode: '+44'),
  (name: 'United States', dialCode: '+1'),
];

class PersonalInformationScreen extends StatelessWidget {
  const PersonalInformationScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final profile = viewModel.profile;
        if (profile == null) {
          return XfxScaffold(
            backgroundColor: colors.surface,
            appBar: const XfxAppBar(showBrandTitle: true),
            body: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: XfxStateView(
                    kind: viewModel.profileLoading
                        ? XfxStateKind.loading
                        : XfxStateKind.unavailable,
                    title: 'Personal information unavailable',
                    message:
                        'Unable to retrieve your personal details. Please try again.',
                    actionLabel: 'Retry',
                    onAction: viewModel.refreshProfile,
                  ),
                ),
              ],
            ),
          );
        }

        final detailItems = <_PersonalInfoRowData>[
          _PersonalInfoRowData(
            icon: Icons.badge_outlined,
            title: 'Legal name',
            subtitle: profile.fullName.isEmpty
                ? 'Not provided yet'
                : profile.fullName,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EditProfileScreen(viewModel: viewModel),
              ),
            ),
          ),
          _PersonalInfoRowData(
            icon: Icons.email_outlined,
            title: 'Email',
            subtitle: AppFormatters.maskEmail(profile.email),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChangeEmailScreen(viewModel: viewModel),
              ),
            ),
          ),
          _PersonalInfoRowData(
            icon: Icons.phone_outlined,
            title: 'Phone',
            subtitle: profile.phoneNumber.isEmpty
                ? 'Not provided yet'
                : _maskPhone(profile.phoneNumber),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChangePhoneScreen(viewModel: viewModel),
              ),
            ),
          ),
          _PersonalInfoRowData(
            icon: Icons.public_rounded,
            title: 'Country',
            subtitle: profile.country.isEmpty
                ? 'Not provided yet'
                : profile.country,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EditProfileScreen(viewModel: viewModel),
              ),
            ),
          ),
          _PersonalInfoRowData(
            icon: Icons.home_outlined,
            title: 'Residential address',
            subtitle: (profile.address == null || profile.address!.isEmpty)
                ? 'Not provided yet'
                : profile.address!,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => UpdateAddressScreen(viewModel: viewModel),
              ),
            ),
          ),
        ];

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              _PersonalInfoHeroCard(
                title: 'Personal information',
                subtitle:
                    'Your verified details are used to protect your account.',
                leadingBadge: Container(
                  width: AppSpacing.quickActionTileSize,
                  height: AppSpacing.quickActionTileSize,
                  decoration: BoxDecoration(
                    color: colors.heroSurface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.heroBorder,
                      width: AppSpacing.borderHairline,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    profile.initials,
                    style: typography.sectionTitle.copyWith(
                      color: colors.heroAccent,
                    ),
                  ),
                ),
                pillIcon: Icons.verified_user_outlined,
                pillLabel: profile.country.isEmpty
                    ? 'Identity details'
                    : profile.country,
              ),
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.only(
                  left: AppSpacing.xs,
                  bottom: AppSpacing.sm,
                ),
                child: Text(
                  'Contact & identity details',
                  style: typography.captionStrong.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              XfxCard(
                elevated: true,
                padding: EdgeInsets.zero,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < detailItems.length; i++)
                        _PersonalInfoMenuRow(
                          item: detailItems[i],
                          showDivider: i < detailItems.length - 1,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              XfxCard(
                elevated: true,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: AppSpacing.iconBadgeSize,
                      height: AppSpacing.iconBadgeSize,
                      decoration: BoxDecoration(
                        color: colors.infoSurface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: AppSpacing.iconSm,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Changes to verified identity details may require a new review.',
                        style: typography.bodyMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              XfxButton(
                label: 'Edit details',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EditProfileScreen(viewModel: viewModel),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
            ],
          ),
        );
      },
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _streetCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _postalCtrl;
  late String _country;

  @override
  void initState() {
    super.initState();
    final p = widget.viewModel.profile;
    _firstNameCtrl = TextEditingController(text: p?.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: p?.lastName ?? '');
    _streetCtrl = TextEditingController(text: p?.address ?? '');
    _cityCtrl = TextEditingController();
    _stateCtrl = TextEditingController();
    _postalCtrl = TextEditingController();
    _country = (p?.country.isNotEmpty ?? false)
        ? p!.country
        : _supportedCountries.first;
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _postalCtrl.dispose();
    super.dispose();
  }

  String? _composeAddress() {
    final parts = [
      _streetCtrl.text.trim(),
      _cityCtrl.text.trim(),
      _stateCtrl.text.trim(),
      _postalCtrl.text.trim(),
    ].where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.updatePersonalInfo(
      firstName: _firstNameCtrl.text,
      lastName: _lastNameCtrl.text,
      country: _country,
      address: _composeAddress(),
    );
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const ProfileSavedScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final countries = _supportedCountries.contains(_country)
        ? _supportedCountries
        : [_country, ..._supportedCountries];

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _PersonalInfoHeroCard(
                  title: 'Edit personal information',
                  subtitle: 'Keep your contact and residential details current.',
                  pillIcon: Icons.edit_outlined,
                  pillLabel: 'Profile details',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxTextField(
                        label: 'First name',
                        controller: _firstNameCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            AppValidators.requiredField(v, label: 'First name'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Last name',
                        controller: _lastNameCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            AppValidators.requiredField(v, label: 'Last name'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: _country,
                        style: typography.inputValue,
                        decoration: const InputDecoration(
                          labelText: 'Country',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        items: countries
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _country = v);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Residential address',
                        controller: _streetCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'City',
                        controller: _cityCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'State / region',
                        controller: _stateCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Postal code',
                        controller: _postalCtrl,
                        textInputAction: TextInputAction.done,
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Save changes',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ProfileSavedScreen extends StatelessWidget {
  const ProfileSavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          const _PersonalInfoHeroCard(
            title: 'Your details are updated',
            subtitle: 'Your account information has been saved.',
            pillIcon: Icons.check_circle_outline_rounded,
            pillLabel: 'Saved',
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            elevated: true,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSpacing.iconBadgeSize,
                  height: AppSpacing.iconBadgeSize,
                  decoration: BoxDecoration(
                    color: colors.successSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.check_rounded,
                    size: AppSpacing.iconMd,
                    color: colors.success,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Changes saved', style: typography.cardTitle),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Contact changes are verified before taking effect.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          XfxButton(
            label: 'Back to profile',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final newEmail = _emailCtrl.text.trim();
    final ok = await widget.viewModel.requestEmailChange(newEmail);
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => EmailChangeVerificationScreen(
            viewModel: widget.viewModel,
            newEmail: newEmail,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final currentEmail = vm.profile?.email ?? '';

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _PersonalInfoHeroCard(
                  title: 'Change email address',
                  subtitle:
                      'Verify your current account before adding a new email.',
                  pillIcon: Icons.email_outlined,
                  pillLabel: 'Email verification required',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Container(
                        width: AppSpacing.iconBadgeSize,
                        height: AppSpacing.iconBadgeSize,
                        decoration: BoxDecoration(
                          color: colors.accentTintSurface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.alternate_email_rounded,
                          size: AppSpacing.iconSm,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current email', style: typography.cardTitle),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              currentEmail.isEmpty
                                  ? 'Unavailable'
                                  : AppFormatters.maskEmail(currentEmail),
                              style: typography.bodyMuted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxTextField(
                        label: 'New email address',
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        validator: AppValidators.email,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'A verification code will be sent to your new email.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Send verification code',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class EmailChangeVerificationScreen extends StatefulWidget {
  const EmailChangeVerificationScreen({
    super.key,
    required this.viewModel,
    required this.newEmail,
  });

  final NotificationsProfileViewModel viewModel;
  final String newEmail;

  @override
  State<EmailChangeVerificationScreen> createState() =>
      _EmailChangeVerificationScreenState();
}

class _EmailChangeVerificationScreenState
    extends State<EmailChangeVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  Timer? _timer;
  int _secondsRemaining = 30;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        t.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final verified = await widget.viewModel.checkEmailVerified();
    if (!mounted) return;
    if (verified == true) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const ProfileSavedScreen(),
        ),
      );
    } else if (verified == false) {
      setState(() {
        _statusMessage =
            'Verification is still pending. Please check your inbox and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                _PersonalInfoHeroCard(
                  title: 'Verify new email',
                  subtitle:
                      'Enter the code sent to ${AppFormatters.maskEmail(widget.newEmail)}.',
                  pillIcon: Icons.mark_email_read_outlined,
                  pillLabel: '6-digit verification code',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxPinInput(
                        controller: _codeCtrl,
                        length: 6,
                        label: 'Verification code',
                        validator: (v) => AppValidators.otp(v, length: 6),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxNavRow(
                        title: 'Resend code',
                        subtitle: _secondsRemaining > 0
                            ? 'Available in $_secondsRemaining seconds'
                            : 'Tap to send a new verification email',
                        showDivider: false,
                        onTap: _secondsRemaining == 0 && !vm.isSubmitting
                            ? () async {
                                final ok = await vm.resendEmailVerification();
                                if (ok && mounted) {
                                  _startCooldown();
                                }
                              }
                            : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Your email changes only after successful verification.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.warning,
                    message: _statusMessage!,
                  ),
                ],
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Confirm email change',
                  isLoading: vm.isSubmitting,
                  onPressed: _confirm,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ChangePhoneScreen extends StatefulWidget {
  const ChangePhoneScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends State<ChangePhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  String _dialCode = _countryDialCodes.first.dialCode;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _phoneCtrl.text.replaceAll(RegExp(r'\s+'), '');
    final fullPhone = raw.startsWith('+') ? raw : '$_dialCode$raw';
    final ok = await widget.viewModel.requestPhoneChangeAndSendOtp(fullPhone);
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PhoneChangeVerificationScreen(
            viewModel: widget.viewModel,
            phoneNumber: fullPhone,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _PersonalInfoHeroCard(
                  title: 'Change phone number',
                  subtitle:
                      'We’ll verify the new number before updating your account.',
                  pillIcon: Icons.sms_outlined,
                  pillLabel: 'SMS verification required',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _dialCode,
                        style: typography.inputValue,
                        decoration: const InputDecoration(
                          labelText: 'Country code',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        items: _countryDialCodes
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.dialCode,
                                child: Text('${c.name} (${c.dialCode})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _dialCode = v);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'New phone number',
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        validator: AppValidators.phone,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Additional authentication may be required for this change.',
                        style: typography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Send OTP',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class PhoneChangeVerificationScreen extends StatefulWidget {
  const PhoneChangeVerificationScreen({
    super.key,
    required this.viewModel,
    required this.phoneNumber,
  });

  final NotificationsProfileViewModel viewModel;
  final String phoneNumber;

  @override
  State<PhoneChangeVerificationScreen> createState() =>
      _PhoneChangeVerificationScreenState();
}

class _PhoneChangeVerificationScreenState
    extends State<PhoneChangeVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpCtrl = TextEditingController();
  Timer? _timer;
  int _secondsRemaining = 30;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        t.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.verifyPhoneOtp(_otpCtrl.text);
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const ProfileSavedScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                _PersonalInfoHeroCard(
                  title: 'Verify new number',
                  subtitle:
                      'Enter the code sent to ${_maskPhone(widget.phoneNumber)}.',
                  pillIcon: Icons.phonelink_lock_rounded,
                  pillLabel: '6-digit SMS code',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxPinInput(
                        controller: _otpCtrl,
                        length: 6,
                        label: 'Verification code',
                        validator: (v) => AppValidators.otp(v, length: 6),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxNavRow(
                        title: 'Resend OTP',
                        subtitle: _secondsRemaining > 0
                            ? 'Available in $_secondsRemaining seconds'
                            : 'Tap to send a new SMS code',
                        showDivider: false,
                        onTap: _secondsRemaining == 0 && !vm.isSubmitting
                            ? () async {
                                final ok = await vm
                                    .resendPhoneOtp(widget.phoneNumber);
                                if (ok && mounted) {
                                  _startCooldown();
                                }
                              }
                            : null,
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Confirm number change',
                  isLoading: vm.isSubmitting,
                  onPressed: _confirm,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class UpdateAddressScreen extends StatefulWidget {
  const UpdateAddressScreen({
    super.key,
    required this.viewModel,
  });

  final NotificationsProfileViewModel viewModel;

  @override
  State<UpdateAddressScreen> createState() => _UpdateAddressScreenState();
}

class _UpdateAddressScreenState extends State<UpdateAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _streetCtrl;
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  late String _country;

  @override
  void initState() {
    super.initState();
    final p = widget.viewModel.profile;
    _streetCtrl = TextEditingController(text: p?.address ?? '');
    _country = (p?.country.isNotEmpty ?? false)
        ? p!.country
        : _supportedCountries.first;
  }

  @override
  void dispose() {
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _postalCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final p = widget.viewModel.profile;
    if (p == null) return;

    final parts = [
      _streetCtrl.text.trim(),
      _cityCtrl.text.trim(),
      _stateCtrl.text.trim(),
      _postalCtrl.text.trim(),
    ].where((s) => s.isNotEmpty).toList();

    final ok = await widget.viewModel.updatePersonalInfo(
      firstName: p.firstName,
      lastName: p.lastName,
      country: _country,
      address: parts.join(', '),
    );
    if (ok && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const ProfileSavedScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final countries = _supportedCountries.contains(_country)
        ? _supportedCountries
        : [_country, ..._supportedCountries];

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                const _PersonalInfoHeroCard(
                  title: 'Update your address',
                  subtitle: 'Use your current residential address.',
                  pillIcon: Icons.home_outlined,
                  pillLabel: 'Residential address',
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
                  elevated: true,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      XfxTextField(
                        label: 'Street address',
                        controller: _streetCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) => AppValidators.requiredField(
                          v,
                          label: 'Street address',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'City',
                        controller: _cityCtrl,
                        textInputAction: TextInputAction.next,
                        validator: (v) =>
                            AppValidators.requiredField(v, label: 'City'),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'State / region',
                        controller: _stateCtrl,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      XfxTextField(
                        label: 'Postal code',
                        controller: _postalCtrl,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: _country,
                        style: typography.inputValue,
                        decoration: const InputDecoration(
                          labelText: 'Country',
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        items: countries
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _country = v);
                        },
                      ),
                    ],
                  ),
                ),
                if (vm.actionError != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  XfxBanner(
                    variant: XfxBannerVariant.error,
                    message: vm.actionError!.message,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                XfxButton(
                  label: 'Save address',
                  isLoading: vm.isSubmitting,
                  onPressed: _submit,
                ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PersonalInfoHeroCard extends StatelessWidget {
  const _PersonalInfoHeroCard({
    required this.title,
    required this.subtitle,
    required this.pillIcon,
    required this.pillLabel,
    this.leadingBadge,
  });

  final String title;
  final String subtitle;
  final IconData pillIcon;
  final String pillLabel;
  final Widget? leadingBadge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.heroGradientStart,
            colors.heroGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: AppSpacing.cardShadowBlur,
            offset: const Offset(0, AppSpacing.cardShadowOffsetY),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        child: Stack(
          children: [
            Positioned(
              right: -AppSpacing.xxxl,
              top: -AppSpacing.xxxl,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.8,
                  height: AppSpacing.huge * 2.8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Positioned(
              left: -AppSpacing.huge,
              bottom: -AppSpacing.huge,
              child: IgnorePointer(
                child: Container(
                  width: AppSpacing.huge * 2.1,
                  height: AppSpacing.huge * 2.1,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.heroSurface,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (leadingBadge != null) ...[
                        leadingBadge!,
                        const SizedBox(width: AppSpacing.md),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: typography.pageTitle.copyWith(
                                color: colors.onPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              subtitle,
                              style: typography.bodyMuted.copyWith(
                                color: colors.heroTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: colors.heroSurface,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      border: Border.all(
                        color: colors.heroBorder,
                        width: AppSpacing.borderHairline,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          pillIcon,
                          size: AppSpacing.iconXs,
                          color: colors.heroAccent,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            pillLabel,
                            style: typography.captionStrong.copyWith(
                              color: colors.onPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonalInfoRowData {
  const _PersonalInfoRowData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
}

class _PersonalInfoMenuRow extends StatelessWidget {
  const _PersonalInfoMenuRow({
    required this.item,
    required this.showDivider,
  });

  final _PersonalInfoRowData item;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.transparent,
          child: InkWell(
            onTap: item.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: AppSpacing.iconBadgeSize,
                    height: AppSpacing.iconBadgeSize,
                    decoration: BoxDecoration(
                      color: colors.accentTintSurface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      item.icon,
                      size: AppSpacing.iconSm,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          item.title,
                          style: typography.cardTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          item.subtitle,
                          style: typography.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AppSpacing.iconSm,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            color: colors.border,
            height: AppSpacing.borderHairline,
            indent: AppSpacing.lg + AppSpacing.iconBadgeSize + AppSpacing.md,
            endIndent: AppSpacing.lg,
          ),
      ],
    );
  }
}
