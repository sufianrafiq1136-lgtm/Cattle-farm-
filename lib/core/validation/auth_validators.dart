abstract final class AuthValidators {
  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address.';
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value, {bool registration = false}) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    // Do not reject older login passwords using the new registration policy.
    if (registration && (value.length < 8 || !RegExp(r'\d').hasMatch(value))) {
      return 'Use at least 8 characters with one number.';
    }
    return null;
  }

  static String? displayName(String? value) {
    final name = value?.trim() ?? '';
    return name.isEmpty || name.length > 100
        ? 'Enter a name between 1 and 100 characters.'
        : null;
  }

  static String? confirmPassword(String? value, String password) =>
      value != password ? 'Passwords do not match.' : null;
}
