import 'package:flutter/services.dart';

/// Formats a Pakistani CNIC / B-Form number as the user types: 13 digits split
/// into 5-7-1 groups by dashes (e.g. 35202-1234567-1). Non-digit input is
/// stripped; input is capped at 13 digits.
class CnicInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digitsOnly.length > 13
        ? digitsOnly.substring(0, 13)
        : digitsOnly;

    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i == 5 || i == 12) buffer.write('-');
      buffer.write(capped[i]);
    }
    final formatted = buffer.toString();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Validates that a CNIC contains exactly 13 digits (dashes optional).
/// Returns null when valid; otherwise returns a user-facing error message.
String? cnicValidator(String? value) {
  if (value == null || value.isEmpty) return 'CNIC is required';
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 13) return 'Enter a valid 13-digit CNIC';
  return null;
}
