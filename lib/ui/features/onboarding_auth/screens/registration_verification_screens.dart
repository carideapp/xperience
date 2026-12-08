import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../domain/models/models.dart';
import '../onboarding_auth_view_model.dart';
import '../widgets/auth_shared_widgets.dart';
import '../widgets/onboarding_auth_sheets.dart';

/// Registration screen matching `Create account.png`.
class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({
    super.key,
    required this.viewModel,
    required this.onAccountCreated,
    required this.onSignIn,
    this.initialReferralCode,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onAccountCreated;
  final VoidCallback onSignIn;
  final String? initialReferralCode;
  final VoidCallback? onBack;

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _countryCtrl = TextEditingController(text: 'Nigeria');
  final _referralCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();

  bool _acceptedTerms = false;
  bool _showTermsError = false;
  bool _isValidatingReferral = false;
  ReferralCodeValidationResult? _referralValidation;
  String? _lastValidatedCode;
  String _passwordStrengthHint =
      'Use 8+ characters with uppercase, lowercase, and a number.';

  @override
  void initState() {
    super.initState();
    final initialRef = widget.initialReferralCode?.trim().toUpperCase();
    if (initialRef != null && initialRef.isNotEmpty) {
      _referralCtrl.text = initialRef;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _verifyReferralCode();
      });
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _countryCtrl.dispose();
    _referralCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  Future<bool> _verifyReferralCode() async {
    final code = _referralCtrl.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _referralValidation = null;
        _lastValidatedCode = null;
      });
      return true;
    }
    if (_isValidatingReferral) return false;
    setState(() => _isValidatingReferral = true);
    final result = await widget.viewModel.validateReferralCode(code);
    if (!mounted) return false;
    setState(() {
      _isValidatingReferral = false;
      _referralValidation = result;
      _lastValidatedCode = code;
    });
    return result.valid;
  }

  void _updatePasswordStrength(String value) {
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasNumber = RegExp(r'[0-9]').hasMatch(value);
    final hasSpecial = RegExp(r'[^A-Za-z0-9]').hasMatch(value);

    String hint;
    if (value.isEmpty) {
      hint = 'Use 8+ characters with uppercase, lowercase, and a number.';
    } else if (value.length >= 12 &&
        hasUpper &&
        hasLower &&
        hasNumber &&
        hasSpecial) {
      hint = 'Strong · 12+ characters with a unique combination.';
    } else if (value.length >= 8 && hasUpper && hasLower && hasNumber) {
      hint = 'Good · Meets minimum security requirements.';
    } else {
      hint =
          'Weak · Include at least 8 characters, uppercase, lowercase, and a number.';
    }

    if (hint != _passwordStrengthHint) {
      setState(() => _passwordStrengthHint = hint);
    }
  }

  Future<void> _selectCountry() async {
    final selected = await showCountryPickerSheet(
      context,
      selectedCountry: _countryCtrl.text,
    );
    if (selected != null && mounted) {
      setState(() => _countryCtrl.text = selected);
    }
  }

  Future<void> _submit() async {
    widget.viewModel.clearError();
    final validForm = _formKey.currentState?.validate() ?? false;
    if (!_acceptedTerms) {
      setState(() => _showTermsError = true);
    }
    if (!validForm || !_acceptedTerms) return;

    final enteredCode = _referralCtrl.text.trim().toUpperCase();
    if (enteredCode.isNotEmpty) {
      if (_lastValidatedCode != enteredCode || _referralValidation == null) {
        final okCode = await _verifyReferralCode();
        if (!okCode || !mounted) return;
      } else if (!_referralValidation!.valid) {
        return;
      }
    }

    final ok = await widget.viewModel.register(
      firstName: _firstNameCtrl.text,
      lastName: _lastNameCtrl.text,
      email: _emailCtrl.text,
      phoneNumber: _phoneCtrl.text,
      country: _countryCtrl.text,
      password: _passwordCtrl.text,
      referralCode: enteredCode.isNotEmpty ? enteredCode : null,
    );
    if (ok && mounted) {
      widget.onAccountCreated();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthHeroHeader(
                    icon: Icons.person_add_alt_1_rounded,
                    badgeLabel: 'New account',
                    emphasizedBadge: true,
                    title: 'Create your account',
                    subtitle: 'Your account starts with a few details.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const AuthIconBadge(
                              icon: Icons.badge_outlined,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'Personal details',
                                style: typography.cardTitle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxTextField(
                          label: 'First name',
                          hint: 'Enter your first name',
                          controller: _firstNameCtrl,
                          textInputAction: TextInputAction.next,
                          validator: (v) => AppValidators.requiredField(
                            v,
                            label: 'First name',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Last name',
                          hint: 'Enter your last name',
                          controller: _lastNameCtrl,
                          textInputAction: TextInputAction.next,
                          validator: (v) => AppValidators.requiredField(
                            v,
                            label: 'Last name',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Email address',
                          hint: 'Enter your email address',
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: AppValidators.email,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Phone number',
                          hint: '+234 800 000 0000',
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: AppValidators.phone,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Country',
                          controller: _countryCtrl,
                          readOnly: true,
                          onTap: _selectCountry,
                          suffix: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: colors.textSecondary,
                          ),
                          validator: (v) => AppValidators.requiredField(
                            v,
                            label: 'Country',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Referral code (Optional)',
                          hint: 'Enter referral code',
                          controller: _referralCtrl,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[A-Za-z0-9]'),
                            ),
                            LengthLimitingTextInputFormatter(16),
                          ],
                          onChanged: (value) {
                            final upper = value.toUpperCase();
                            if (upper != value) {
                              _referralCtrl.value = TextEditingValue(
                                text: upper,
                                selection: TextSelection.collapsed(
                                  offset: upper.length,
                                ),
                              );
                            }
                            if (_referralValidation != null) {
                              setState(() {
                                _referralValidation = null;
                                _lastValidatedCode = null;
                              });
                            } else {
                              setState(() {});
                            }
                          },
                          suffix: _isValidatingReferral
                              ? Padding(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  child: SizedBox(
                                    width: AppSpacing.iconSm,
                                    height: AppSpacing.iconSm,
                                    child: CircularProgressIndicator(
                                      strokeWidth:
                                          AppSpacing.spinnerStrokeWidthCompact,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        colors.primary,
                                      ),
                                    ),
                                  ),
                                )
                              : TextButton(
                                  onPressed: _referralCtrl.text.trim().isEmpty
                                      ? null
                                      : _verifyReferralCode,
                                  child: Text(
                                    'Verify',
                                    style: typography.buttonCompact.copyWith(
                                      color: colors.primary,
                                    ),
                                  ),
                                ),
                        ),
                        if (_referralValidation != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _referralValidation!.valid
                                ? 'Referral code verified${_referralValidation!.referrerFirstName != null ? ' · Referred by ${_referralValidation!.referrerFirstName}' : ''}'
                                : (_referralValidation!.reason ??
                                    'Invalid referral code.'),
                            style: typography.caption.copyWith(
                              color: _referralValidation!.valid
                                  ? colors.success
                                  : colors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const AuthIconBadge(
                              icon: Icons.lock_outline_rounded,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                'Account security',
                                style: typography.cardTitle,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxTextField(
                          label: 'Password',
                          hint: 'Create a strong password',
                          controller: _passwordCtrl,
                          obscureText: true,
                          textInputAction: TextInputAction.next,
                          onChanged: _updatePasswordStrength,
                          validator: AppValidators.password,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Confirm password',
                          hint: 'Re-enter your password',
                          controller: _confirmPasswordCtrl,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          validator: (v) => AppValidators.confirmPassword(
                            v,
                            _passwordCtrl.text,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(_passwordStrengthHint, style: typography.caption),
                        const SizedBox(height: AppSpacing.md),
                        AuthCheckboxRow(
                          value: _acceptedTerms,
                          onChanged: (val) => setState(() {
                            _acceptedTerms = val;
                            if (val) _showTermsError = false;
                          }),
                          label:
                              'I accept the Terms, Privacy Policy and Risk Disclosure.',
                          onLabelTap: () => showDisclosureSheet(context),
                        ),
                        if (_showTermsError) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'You must accept the Terms, Privacy Policy and Risk Disclosure to continue.',
                            style: typography.caption.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  XfxButton(
                    label: 'Create Account',
                    isLoading: vm.isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  XfxButton(
                    label: 'Already registered? Sign in',
                    variant: XfxButtonVariant.secondary,
                    onPressed: vm.isLoading ? null : widget.onSignIn,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Account created confirmation screen matching `Account created.png`.
class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({
    super.key,
    required this.onContinueToHome,
    this.onBack,
  });

  final VoidCallback onContinueToHome;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return XfxScaffold(
      backgroundColor: colors.surface,
      appBar: XfxAppBar(
        showBrandTitle: true,
        showBack: onBack != null,
        onBack: onBack,
      ),
      body: SingleChildScrollView(
        padding: AppSpacing.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthHeroHeader(
              icon: Icons.verified_rounded,
              badgeLabel: 'Account ready',
              emphasizedBadge: true,
              title: 'You’re ready to begin',
              subtitle: 'Your account and security preferences are set.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthInfoCard(
              icon: Icons.check_rounded,
              badgeBackground: colors.successSurface,
              badgeIconColor: colors.success,
              title: 'Account verified',
              body:
                  'Explore investment packages and review the risk disclosures before investing.',
            ),
            const SizedBox(height: AppSpacing.xl),
            XfxButton(
              label: 'Continue to Home',
              onPressed: onContinueToHome,
            ),
          ],
        ),
      ),
    );
  }
}

/// Email verification screen matching `Email verification.png`.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    required this.viewModel,
    required this.onVerified,
    this.email,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onVerified;
  final String? email;
  final VoidCallback? onBack;

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyEmail() async {
    widget.viewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.verifyEmailOtp(_codeCtrl.text);
    if (ok && mounted) {
      widget.onVerified();
    }
  }

  Future<void> _resendCode() async {
    if (!widget.viewModel.canResend) return;
    final ok = await widget.viewModel.sendEmailVerification();
    if (ok && mounted) {
      showAuthSnackBar(context, 'Verification code sent to your email.');
    }
  }

  Future<void> _changeEmail(String? currentEmail) async {
    final updated = await showChangeEmailSheet(
      context,
      currentEmail: currentEmail,
    );
    if (updated != null && mounted) {
      final ok = await widget.viewModel.updatePendingEmail(updated);
      if (ok && mounted) {
        showAuthSnackBar(context, 'Verification sent to $updated.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final rawEmail = vm.pendingEmail ?? widget.email ?? '';
        final masked =
            rawEmail.isEmpty ? 'your email address' : maskEmailAddress(rawEmail);

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthHeroHeader(
                    icon: Icons.mark_email_read_outlined,
                    badgeLabel: 'Email verification',
                    emphasizedBadge: true,
                    title: 'Verify your email',
                    subtitle: 'Enter the six-digit code sent to $masked.',
                    footer: AuthHeroPill(
                      icon: Icons.schedule_rounded,
                      label:
                          'Code expires in ${formatCountdownMmSs(vm.codeExpirySeconds)}',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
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
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Verify email',
                          isLoading: vm.isLoading,
                          onPressed: _verifyEmail,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthActionListCard(
                    items: [
                      AuthActionRowItem(
                        icon: Icons.refresh_rounded,
                        title: 'Resend code',
                        subtitle: vm.resendCooldownSeconds > 0
                            ? 'Available after ${vm.resendCooldownSeconds} seconds'
                            : 'Send a fresh verification email',
                        onTap: vm.canResend ? _resendCode : null,
                      ),
                      AuthActionRowItem(
                        icon: Icons.alternate_email_rounded,
                        title: 'Change email address',
                        subtitle:
                            rawEmail.isEmpty ? 'Update email address' : masked,
                        onTap: vm.isLoading
                            ? null
                            : () => _changeEmail(rawEmail),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Phone verification entry screen matching `Phone verification.png`.
class PhoneVerificationScreen extends StatefulWidget {
  const PhoneVerificationScreen({
    super.key,
    required this.viewModel,
    required this.onCodeSent,
    this.initialPhone,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final ValueChanged<String> onCodeSent;
  final String? initialPhone;
  final VoidCallback? onBack;

  @override
  State<PhoneVerificationScreen> createState() =>
      _PhoneVerificationScreenState();
}

class _PhoneVerificationScreenState extends State<PhoneVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneCtrl = TextEditingController();
  late final TextEditingController _countryCodeCtrl;
  CountryDialOption _selectedCountry = kSupportedCountries.first;

  @override
  void initState() {
    super.initState();
    _countryCodeCtrl = TextEditingController(
      text: '${_selectedCountry.country} (${_selectedCountry.dialCode})',
    );
    final initial = widget.initialPhone ?? widget.viewModel.pendingPhone;
    if (initial != null && initial.isNotEmpty) {
      _phoneCtrl.text = initial;
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _countryCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCountryCode() async {
    final picked = await showCountryCodePickerSheet(
      context,
      selectedDialCode: _selectedCountry.dialCode,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedCountry = picked;
        _countryCodeCtrl.text = '${picked.country} (${picked.dialCode})';
      });
    }
  }

  Future<void> _sendCode() async {
    widget.viewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final raw = _phoneCtrl.text.trim();
    final fullPhone = raw.startsWith('+')
        ? raw
        : '${_selectedCountry.dialCode}${raw.replaceFirst(RegExp(r'^0+'), '')}';

    final ok = await widget.viewModel.sendPhoneOtp(fullPhone);
    if (ok && mounted) {
      widget.onCodeSent(fullPhone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthHeroHeader(
                    icon: Icons.sms_outlined,
                    badgeLabel: 'SMS security',
                    emphasizedBadge: true,
                    title: 'Verify your phone',
                    subtitle:
                        'Add a number for account verification and security alerts.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
                  XfxCard(
                    elevated: true,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        XfxTextField(
                          label: 'Country code',
                          controller: _countryCodeCtrl,
                          readOnly: true,
                          onTap: _pickCountryCode,
                          suffix: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XfxTextField(
                          label: 'Phone number',
                          hint: '800 000 0000',
                          controller: _phoneCtrl,
                          keyboardType: TextInputType.phone,
                          validator: AppValidators.phone,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Send verification code',
                          isLoading: vm.isLoading,
                          onPressed: _sendCode,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Phone SMS OTP screen matching `Phone code.png`.
class PhoneCodeScreen extends StatefulWidget {
  const PhoneCodeScreen({
    super.key,
    required this.viewModel,
    required this.onVerified,
    this.phoneNumber,
    this.onChangeNumber,
    this.onBack,
  });

  final OnboardingAuthViewModel viewModel;
  final VoidCallback onVerified;
  final String? phoneNumber;
  final VoidCallback? onChangeNumber;
  final VoidCallback? onBack;

  @override
  State<PhoneCodeScreen> createState() => _PhoneCodeScreenState();
}

class _PhoneCodeScreenState extends State<PhoneCodeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpCtrl = TextEditingController();

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _verifyPhone() async {
    widget.viewModel.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ok = await widget.viewModel.verifyPhoneOtp(_otpCtrl.text);
    if (ok && mounted) {
      widget.onVerified();
    }
  }

  Future<void> _resendOtp(String rawPhone) async {
    if (!widget.viewModel.canResend || rawPhone.isEmpty) return;
    final ok = await widget.viewModel.sendPhoneOtp(rawPhone);
    if (ok && mounted) {
      showAuthSnackBar(context, 'OTP sent.');
    }
  }

  Future<void> _changePhone(String rawPhone) async {
    if (widget.onChangeNumber != null) {
      widget.onChangeNumber!();
      return;
    }
    final updated = await showChangePhoneSheet(
      context,
      currentPhone: rawPhone,
    );
    if (updated != null && mounted) {
      final ok = await widget.viewModel.updatePendingPhone(updated);
      if (ok && mounted) {
        showAuthSnackBar(context, 'OTP sent to ${maskPhoneNumber(updated)}.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final rawPhone = vm.pendingPhone ?? widget.phoneNumber ?? '';
        final masked = rawPhone.isEmpty
            ? 'your phone number'
            : maskPhoneNumber(rawPhone);

        return XfxScaffold(
          backgroundColor: colors.surface,
          appBar: XfxAppBar(
            showBrandTitle: true,
            onBack: widget.onBack,
          ),
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AuthHeroHeader(
                    icon: Icons.phonelink_lock_rounded,
                    badgeLabel: 'SMS verification',
                    emphasizedBadge: true,
                    title: 'Enter your phone code',
                    subtitle: 'Enter the six-digit code sent to $masked.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (vm.error != null) AuthErrorBanner(error: vm.error!),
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
                        const SizedBox(height: AppSpacing.lg),
                        XfxButton(
                          label: 'Verify phone',
                          isLoading: vm.isLoading,
                          onPressed: _verifyPhone,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AuthActionListCard(
                    items: [
                      AuthActionRowItem(
                        icon: Icons.refresh_rounded,
                        title: 'Resend OTP',
                        subtitle: vm.resendCooldownSeconds > 0
                            ? 'Available after ${vm.resendCooldownSeconds} seconds'
                            : 'Send a new SMS verification code',
                        onTap: vm.canResend ? () => _resendOtp(rawPhone) : null,
                      ),
                      AuthActionRowItem(
                        icon: Icons.edit_outlined,
                        title: 'Change number',
                        subtitle:
                            rawPhone.isEmpty ? 'Update phone number' : masked,
                        onTap: vm.isLoading
                            ? null
                            : () => _changePhone(rawPhone),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
