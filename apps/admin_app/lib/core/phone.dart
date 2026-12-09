/// Normalises and formats Indian mobile numbers (`+91XXXXXXXXXX`), matching the API's `normalizeIndianPhone`.
abstract final class IndianPhone {
  static final RegExp _formattingChars = RegExp(r'[\s()-]');
  static final RegExp _tenDigits = RegExp(r'^\d{10}$');
  static final RegExp _zeroPrefixed = RegExp(r'^0\d{10}$');
  static final RegExp _countryPrefixed = RegExp(r'^91\d{10}$');
  static final RegExp _validLocal = RegExp(r'^[6-9]\d{9}$');

  /// Normalises `"9876543210"`, `"09876543210"`, `"919876543210"`, or `"+91 98765 43210"` to `"+919876543210"`.
  /// Returns `null` when [input] is not a valid 10-digit Indian mobile number.
  static String? normalize(String input) {
    var digits = input.trim().replaceAll(_formattingChars, '');
    if (digits.startsWith('+')) {
      digits = digits.substring(1);
    }
    final String local;
    if (_countryPrefixed.hasMatch(digits)) {
      local = digits.substring(2);
    } else if (_zeroPrefixed.hasMatch(digits)) {
      local = digits.substring(1);
    } else if (_tenDigits.hasMatch(digits)) {
      local = digits;
    } else {
      return null;
    }
    return _validLocal.hasMatch(local) ? '+91$local' : null;
  }

  /// Formats `"+919876543210"` as `"+91 98765 43210"` for display.
  static String display(String phone) {
    final normalized = normalize(phone);
    if (normalized == null) return phone;
    final digits = normalized.substring(3);
    return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
  }
}
