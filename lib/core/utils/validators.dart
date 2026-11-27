/// Input validators for forms across the investor app.
abstract final class AppValidators {
  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required.';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email address is required.';
    }
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required.';
    }
    final digits = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(digits)) {
      return 'Enter a valid phone number.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value) ||
        !RegExp(r'[a-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include uppercase, lowercase, and a number.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != original) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? amount(
    String? value, {
    double? min,
    double? max,
    String currencySymbol = '',
  }) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter an amount.';
    }
    final cleaned = value.replaceAll(',', '').trim();
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid amount greater than zero.';
    }
    if (min != null && parsed < min) {
      return 'Minimum amount is $currencySymbol${min.toStringAsFixed(2)}.';
    }
    if (max != null && parsed > max) {
      return 'Maximum amount is $currencySymbol${max.toStringAsFixed(2)}.';
    }
    return null;
  }

  static String? pin(String? value, {int length = 4}) {
    if (value == null || value.trim().length != length) {
      return 'Enter your $length-digit PIN.';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value.trim())) {
      return 'PIN must contain digits only.';
    }
    return null;
  }

  static String? otp(String? value, {int length = 6}) {
    if (value == null || value.trim().length != length) {
      return 'Enter the $length-digit verification code.';
    }
    if (!RegExp(r'^[0-9]+$').hasMatch(value.trim())) {
      return 'Verification code must contain digits only.';
    }
    return null;
  }
}
