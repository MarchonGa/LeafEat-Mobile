import 'package:flutter/services.dart';

/// Treats typed digits as cents, without floating-point arithmetic.
class CentCurrencyFormatter extends TextInputFormatter {
  const CentCurrencyFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final significant = digits.replaceFirst(RegExp(r'^0+'), '');
    // PostgreSQL decimal(10,2) allows ten digits including cents.
    if (significant.length > 10) return oldValue;
    final padded = significant.padLeft(3, '0');
    final split = padded.length - 2;
    final text = '${padded.substring(0, split)},${padded.substring(split)}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
