import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/core/input/document_input_formatter.dart';

void main() {
  test('CNPJ inserts separators and limits digits', () {
    const formatter = DocumentInputFormatter.cnpj();
    expect(formatter.format('12345678000190'), '12.345.678/0001-90');
    expect(formatter.format('12.345.678/0001-9099'), '12.345.678/0001-90');
    expect(formatter.format('123'), '12.3');
  });

  test('CEP accepts typing and pasting', () {
    const formatter = DocumentInputFormatter.cep();
    expect(formatter.format('62800000'), '62800-000');
    expect(formatter.format('62800-000'), '62800-000');
    expect(formatter.format('62800'), '62800');
    final result = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '628000',
        selection: TextSelection.collapsed(offset: 6),
      ),
    );
    expect(result.text, '62800-0');
    expect(result.selection.extentOffset, 7);
  });
}
