import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/widgets.dart';
import 'auth_shared_widgets.dart';

class CountryDialOption {
  const CountryDialOption({
    required this.country,
    required this.dialCode,
  });

  final String country;
  final String dialCode;
}

const List<CountryDialOption> kSupportedCountries = [
  CountryDialOption(country: 'Nigeria', dialCode: '+234'),
  CountryDialOption(country: 'Ghana', dialCode: '+233'),
  CountryDialOption(country: 'Kenya', dialCode: '+254'),
  CountryDialOption(country: 'South Africa', dialCode: '+27'),
  CountryDialOption(country: 'United Kingdom', dialCode: '+44'),
  CountryDialOption(country: 'United States', dialCode: '+1'),
];

/// Bottom sheet for selecting a country of residence.
Future<String?> showCountryPickerSheet(
  BuildContext context, {
  String? selectedCountry,
}) {
  return showXfxBottomSheet<String>(
    context: context,
    title: 'Select country',
    subtitle: 'Choose your country of residence.',
    child: XfxCard(
      elevated: true,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < kSupportedCountries.length; i++)
            XfxNavRow(
              title: kSupportedCountries[i].country,
              trailing: selectedCountry == kSupportedCountries[i].country
                  ? Container(
                      width: AppSpacing.iconLg,
                      height: AppSpacing.iconLg,
                      decoration: BoxDecoration(
                        color: context.colors.accentTintSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconXs,
                        color: context.colors.primary,
                      ),
                    )
                  : null,
              showDivider: i < kSupportedCountries.length - 1,
              onTap: () => Navigator.of(context).pop(
                kSupportedCountries[i].country,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Bottom sheet for selecting a country calling code.
Future<CountryDialOption?> showCountryCodePickerSheet(
  BuildContext context, {
  String? selectedDialCode,
}) {
  return showXfxBottomSheet<CountryDialOption>(
    context: context,
    title: 'Select country code',
    subtitle: 'Choose the calling code for your phone number.',
    child: XfxCard(
      elevated: true,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < kSupportedCountries.length; i++)
            XfxNavRow(
              title:
                  '${kSupportedCountries[i].country} (${kSupportedCountries[i].dialCode})',
              trailing: selectedDialCode == kSupportedCountries[i].dialCode
                  ? Container(
                      width: AppSpacing.iconLg,
                      height: AppSpacing.iconLg,
                      decoration: BoxDecoration(
                        color: context.colors.accentTintSurface,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.check_rounded,
                        size: AppSpacing.iconXs,
                        color: context.colors.primary,
                      ),
                    )
                  : null,
              showDivider: i < kSupportedCountries.length - 1,
              onTap: () => Navigator.of(context).pop(kSupportedCountries[i]),
            ),
        ],
      ),
    ),
  );
}

/// Bottom sheet for updating the verification email address.
Future<String?> showChangeEmailSheet(
  BuildContext context, {
  String? currentEmail,
}) {
  final controller = TextEditingController(text: currentEmail ?? '');
  final formKey = GlobalKey<FormState>();

  return showXfxBottomSheet<String>(
    context: context,
    title: 'Change email address',
    subtitle: 'Enter a new email address to receive your verification code.',
    child: Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          XfxTextField(
            label: 'New email address',
            hint: 'Enter your email address',
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            validator: AppValidators.email,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Update email',
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
          ),
        ],
      ),
    ),
  );
}

/// Bottom sheet for updating the verification phone number.
Future<String?> showChangePhoneSheet(
  BuildContext context, {
  String? currentPhone,
}) {
  final controller = TextEditingController(text: currentPhone ?? '');
  final formKey = GlobalKey<FormState>();

  return showXfxBottomSheet<String>(
    context: context,
    title: 'Change phone number',
    subtitle: 'Enter a new phone number to receive an SMS verification code.',
    child: Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          XfxTextField(
            label: 'Phone number',
            hint: '+234 800 000 0000',
            controller: controller,
            keyboardType: TextInputType.phone,
            validator: AppValidators.phone,
          ),
          const SizedBox(height: AppSpacing.lg),
          XfxButton(
            label: 'Send verification code',
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(context).pop(controller.text.trim());
              }
            },
          ),
        ],
      ),
    ),
  );
}

/// Bottom sheet displaying terms, privacy, and risk disclosure summary.
Future<void> showDisclosureSheet(BuildContext context) {
  return showXfxBottomSheet<void>(
    context: context,
    title: 'Terms, Privacy & Risk Disclosure',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthInfoCard(
          icon: Icons.gpp_maybe_outlined,
          title: 'Investment risk disclosure',
          body:
              'Investments involve risk and returns are not guaranteed. Past reported performance does not guarantee future results.',
        ),
        const SizedBox(height: AppSpacing.md),
        const AuthInfoCard(
          icon: Icons.verified_user_outlined,
          title: 'Data protection',
          body:
              'Your personal data and financial records are protected under strict access controls and encrypted transport.',
        ),
        const SizedBox(height: AppSpacing.lg),
        XfxButton(
          label: 'Close',
          variant: XfxButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
  );
}
