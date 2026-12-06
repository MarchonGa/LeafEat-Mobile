import 'package:flutter/services.dart';

class DocumentInputFormatter extends TextInputFormatter {
  const DocumentInputFormatter.cnpj() : pattern = '##.###.###/####-##';
  const DocumentInputFormatter.cep() : pattern = '#####-###';

  final String pattern;

  String format(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    final buffer = StringBuffer();
    var index = 0;
    for (final character in pattern.split('')) {
      if (index >= digits.length) break;
      if (character == '#') {
        buffer.write(digits[index++]);
      } else {
        buffer.write(character);
      }
    }
    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = format(newValue.text);
    final rawOffset = newValue.selection.extentOffset;
    final offset = rawOffset < 0
        ? newValue.text.length
        : rawOffset.clamp(0, newValue.text.length).toInt();
    final digitsBefore = newValue.text.substring(0, offset)
        .replaceAll(RegExp(r'[^0-9]'), '').length;
    var cursor = 0;
    var count = 0;
    while (cursor < formatted.length && count < digitsBefore) {
      if (RegExp(r'[0-9]').hasMatch(formatted[cursor])) count++;
      cursor++;
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}
