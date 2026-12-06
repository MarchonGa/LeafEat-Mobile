import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/core/formatters/cent_currency_formatter.dart';

void main() {
  const formatter = CentCurrencyFormatter();

  test('digits shift cents like a banking app', () {
    var value = const TextEditingValue(text: '0,00');
    for (final entry in ['1', '2', '3', '4']) {
      final typed = value.text + entry;
      value = formatter.formatEditUpdate(
        value, TextEditingValue(text: typed),
      );
      final expected = {'1': '0,01', '2': '0,12', '3': '1,23', '4': '12,34'};
      expect(value.text, expected[entry]);
      expect(value.selection.baseOffset, value.text.length);
    }
    expect(formatter.formatEditUpdate(
      value, const TextEditingValue(text: '12,3'),
    ).text, '1,23');
  });

  test('clearing restores zero and excessive digits are rejected', () {
    const old = TextEditingValue(text: '12,34');
    expect(formatter.formatEditUpdate(old, TextEditingValue.empty).text, '0,00');
    expect(formatter.formatEditUpdate(
      old, const TextEditingValue(text: '12345678901'),
    ), old);
  });
}
