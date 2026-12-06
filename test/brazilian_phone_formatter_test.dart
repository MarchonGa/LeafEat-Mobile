import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:leafeat_mobile/core/input/brazilian_phone_formatter.dart';

void main() {
  const formatter = BrazilianPhoneFormatter();
  test('formats progressively according to local number length', () {
    expect(formatter.format('8'), '(8');
    expect(formatter.format('88'), '(88');
    expect(formatter.format('889'), '(88) 9');
    expect(formatter.format('88988888'), '(88) 9888-88');
    expect(formatter.format('8891231234'), '(88) 9123-1234');
    expect(formatter.format('88981817839'), '(88) 98181-7839');
    expect(formatter.format('(88) 98181-783'), '(88) 9818-1783');
    expect(formatter.format('88988888888'), '(88) 98888-8888');
    expect(formatter.format('8833333333'), '(88) 3333-3333');
  });
  test('keeps cursor after the typed digit', () {
    final value = formatter.formatEditUpdate(
      const TextEditingValue(text: '(88'),
      const TextEditingValue(text: '(889', selection: TextSelection.collapsed(offset: 4)),
    );
    expect(value.text, '(88) 9');
    expect(value.selection.extentOffset, value.text.length);
  });
}
