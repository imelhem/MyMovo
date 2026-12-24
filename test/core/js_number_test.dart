import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/core/js_number.dart';

void main() {
  test('Number() reads whole strings like JS', () {
    expect(jsNumber(''), 0);
    expect(jsNumber('   '), 0);
    expect(jsNumber(' 12.5 '), 12.5);
    expect(jsNumber('1e3'), 1000);
    expect(jsNumber('.5'), 0.5);
    expect(jsNumber('5.'), 5);
    expect(jsNumber('-3'), -3);
    expect(jsNumber('0x10'), 16);
    expect(jsNumber('Infinity'), double.infinity);
    expect(jsNumber('12abc').isNaN, isTrue);
    expect(jsNumber('1,5').isNaN, isTrue);
    expect(jsNumber('-0x10').isNaN, isTrue);
  });

  test('parseFloat() reads the leading number like JS', () {
    expect(jsParseFloat('12abc'), 12);
    expect(jsParseFloat('  3.5e2x'), 350);
    expect(jsParseFloat('1,5'), 1);
    expect(jsParseFloat('0x10'), 0);
    expect(jsParseFloat('').isNaN, isTrue);
    expect(jsParseFloat('abc').isNaN, isTrue);
    expect(jsParseFloat('-Infinityx'), double.negativeInfinity);
  });
}
