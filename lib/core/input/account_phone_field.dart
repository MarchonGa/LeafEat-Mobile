import 'package:flutter/material.dart';
import 'package:phone_form_field/phone_form_field.dart';
import 'brazilian_phone_formatter.dart';

class AccountPhoneField extends StatefulWidget {
  const AccountPhoneField({required this.controller, this.required = true, super.key});
  final TextEditingController controller;
  final bool required;
  @override
  State<AccountPhoneField> createState() => _AccountPhoneFieldState();
}

class _AccountPhoneFieldState extends State<AccountPhoneField> {
  late bool _international;
  late final TextEditingController _local;
  late final PhoneController _phone;

  @override
  void initState() {
    super.initState();
    final value = widget.controller.text;
    _international = value.isNotEmpty && !value.startsWith('+55');
    _local = TextEditingController(text: const BrazilianPhoneFormatter().format(
      value.startsWith('+55') ? value.substring(3) : '',
    ));
    _phone = PhoneController(initialValue: PhoneNumber.parse(_international ? value : '+55'));
  }

  @override
  void dispose() {
    _local.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (_international)
        PhoneFormField(
          controller: _phone,
          decoration: const InputDecoration(labelText: 'Telefone', border: OutlineInputBorder()),
          countrySelectorNavigator: const CountrySelectorNavigator.modalBottomSheet(favorites: [IsoCode.BR, IsoCode.PT, IsoCode.US]),
          validator: PhoneValidator.compose([
            PhoneValidator.required(context, errorText: 'Informe o telefone.'),
            PhoneValidator.valid(context, errorText: 'Informe um telefone válido.'),
          ]),
          onChanged: (phone) => widget.controller.text = '+${phone.countryCode}${phone.nsn}',
          keyboardType: TextInputType.phone,
          shouldLimitLengthByCountry: true,
        )
      else
        TextFormField(
          controller: _local,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: const [BrazilianPhoneFormatter()],
          decoration: const InputDecoration(labelText: 'Telefone', prefixText: '+55 ', hintText: '(88) 98888-8888', border: OutlineInputBorder()),
          onChanged: (value) {
            final digits = BrazilianPhoneFormatter.digits(value);
            widget.controller.text = digits.isEmpty ? '' : '+55$digits';
          },
          validator: (value) {
            final digits = BrazilianPhoneFormatter.digits(value ?? '');
            if (digits.isEmpty && !widget.required) return null;
            if (!RegExp(r'^[1-9][0-9](9[0-9]{8}|[2-5][0-9]{7})$').hasMatch(digits)) {
              return 'Informe DDD e telefone válido.';
            }
            return null;
          },
        ),
      TextButton(
        onPressed: () => setState(() {
          _international = !_international;
          if (_international) {
            widget.controller.text = '+${_phone.value.countryCode}${_phone.value.nsn}';
          } else {
            final digits = BrazilianPhoneFormatter.digits(_local.text);
            widget.controller.text = digits.isEmpty ? '' : '+55$digits';
          }
        }),
        child: Text(_international ? 'Usar telefone brasileiro' : 'Usar outro país'),
      ),
    ],
  );
}
