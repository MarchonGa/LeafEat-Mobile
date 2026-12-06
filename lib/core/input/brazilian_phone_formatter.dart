import 'package:flutter/services.dart';

class BrazilianPhoneFormatter extends TextInputFormatter {
  const BrazilianPhoneFormatter();
  static String digits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');
  String format(String value) {
    var raw = digits(value);
    if (raw.length > 11) raw = raw.substring(0, 11);
    if (raw.isEmpty) return '';
    if (raw.length <= 2) return '($raw';
    final local = raw.substring(2);
    // Use the number of digits, not the first digit, to choose the mask.
    final split = local.length > 8 ? 5 : 4;
    return '(${raw.substring(0, 2)}) ${local.length <= split ? local : '${local.substring(0, split)}-${local.substring(split)}'}';
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final formatted = format(newValue.text);
    final offset = newValue.selection.extentOffset.clamp(0, newValue.text.length).toInt();
    final count = digits(newValue.text.substring(0, offset)).length;
    var cursor = 0;
    var seen = 0;
    while (cursor < formatted.length && seen < count) {
      if (RegExp(r'[0-9]').hasMatch(formatted[cursor])) seen++;
      cursor++;
    }
    return TextEditingValue(text: formatted, selection: TextSelection.collapsed(offset: cursor));
  }
}
