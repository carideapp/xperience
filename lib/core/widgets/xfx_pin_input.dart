import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/theme.dart';

/// Numeric code / PIN input field for OTPs (6 digits) and Transaction PINs (4 digits).
class XfxPinInput extends StatelessWidget {
  const XfxPinInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.obscureText = false,
    this.label = 'Verification code',
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final int length;
  final bool obscureText;
  final String label;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    return TextFormField(
      controller: controller,
      validator: validator,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: TextInputType.number,
      maxLength: length,
      textAlign: TextAlign.center,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: typography.financialMedium.copyWith(letterSpacing: 8),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
    );
  }
}
