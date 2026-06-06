import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/utils/cnic_formatter.dart';

TextEditingValue _format(String input) {
  final formatter = CnicInputFormatter();
  return formatter.formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(offset: input.length),
    ),
  );
}

void main() {
  group('CnicInputFormatter', () {
    test('inserts first dash after 5 digits', () {
      expect(_format('35202').text, '35202');
      expect(_format('352021').text, '35202-1');
    });

    test('inserts second dash after 12 digits', () {
      expect(_format('352021234567').text, '35202-1234567');
      expect(_format('3520212345671').text, '35202-1234567-1');
    });

    test('caps at 13 digits even if user types more', () {
      expect(_format('35202123456712345').text, '35202-1234567-1');
    });

    test('strips non-digit characters', () {
      expect(_format('abc35202xyz1234567!1').text, '35202-1234567-1');
    });

    test('handles already-formatted input idempotently', () {
      expect(_format('35202-1234567-1').text, '35202-1234567-1');
    });

    test('empty input stays empty', () {
      expect(_format('').text, '');
    });

    test('places caret at end of formatted text', () {
      final result = _format('352021');
      expect(result.selection.baseOffset, result.text.length);
    });
  });

  group('cnicValidator', () {
    test('returns required message on empty', () {
      expect(cnicValidator(''), 'CNIC is required');
      expect(cnicValidator(null), 'CNIC is required');
    });

    test('returns invalid message when fewer than 13 digits', () {
      expect(cnicValidator('35202-1234567'), 'Enter a valid 13-digit CNIC');
      expect(cnicValidator('1234'), 'Enter a valid 13-digit CNIC');
    });

    test('accepts exactly 13 digits with dashes', () {
      expect(cnicValidator('35202-1234567-1'), null);
    });

    test('accepts exactly 13 digits without dashes', () {
      expect(cnicValidator('3520212345671'), null);
    });
  });
}
