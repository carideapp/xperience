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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final profile = viewModel.profile;
        if (profile == null) {
          return XfxScaffold(
            appBar: const XfxAppBar(showBrandTitle: true),
            body: XfxStateView(
              kind: viewModel.profileLoading
                  ? XfxStateKind.loading
                  : XfxStateKind.unavailable,
              title: 'Personal information unavailable',
              message:
                  'Unable to retrieve your personal details. Please try again.',
              actionLabel: 'Retry',
              onAction: viewModel.refreshProfile,
            ),
          );
        }

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              Text('Personal information', style: typography.pageTitle),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Your verified details are used to protect your account.',
                style: typography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.lg),
              XfxNavRow(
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
              XfxNavRow(
                title: 'Email',
                subtitle: AppFormatters.maskEmail(profile.email),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChangeEmailScreen(viewModel: viewModel),
                  ),
                ),
              ),
              XfxNavRow(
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
              XfxNavRow(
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
              XfxNavRow(
                title: 'Residential address',
                subtitle: (profile.address == null || profile.address!.isEmpty)
                    ? 'Not provided yet'
                    : profile.address!,
                showDivider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => UpdateAddressScreen(viewModel: viewModel),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Changes to verified identity details may require a new review.',
                style: typography.bodyMuted,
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
    final typography = context.typography;
    final countries = _supportedCountries.contains(_country)
        ? _supportedCountries
        : [_country, ..._supportedCountries];

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Edit personal information', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Keep your contact and residential details current.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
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
                const SizedBox(height: AppSpacing.xl),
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
      appBar: const XfxAppBar(showBrandTitle: true),
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: [
          Text('Your details are updated', style: typography.pageTitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Your account information has been saved.',
            style: typography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_rounded,
                  size: AppSpacing.iconMd,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.sm),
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final currentEmail = vm.profile?.email ?? '';

        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Change email address', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Verify your current account before adding a new email.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxCard(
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
                const SizedBox(height: AppSpacing.md),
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Verify new email', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Enter the code sent to ${AppFormatters.maskEmail(widget.newEmail)}.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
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
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Your email changes only after successful verification.',
                  style: typography.bodyMuted,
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Change phone number', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'We’ll verify the new number before updating your account.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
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
    final typography = context.typography;

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Verify new number', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Enter the code sent to ${_maskPhone(widget.phoneNumber)}.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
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
                          final ok =
                              await vm.resendPhoneOtp(widget.phoneNumber);
                          if (ok && mounted) {
                            _startCooldown();
                          }
                        }
                      : null,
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
    final typography = context.typography;
    final countries = _supportedCountries.contains(_country)
        ? _supportedCountries
        : [_country, ..._supportedCountries];

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          appBar: const XfxAppBar(showBrandTitle: true),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                Text('Update your address', style: typography.pageTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Use your current residential address.',
                  style: typography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.lg),
                XfxTextField(
                  label: 'Street address',
                  controller: _streetCtrl,
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      AppValidators.requiredField(v, label: 'Street address'),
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
              ],
            ),
          ),
        );
      },
    );
  }
}
