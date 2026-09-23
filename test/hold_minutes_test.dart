import 'package:bike_share/config.dart';
import 'package:bike_share/models/hold_minutes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts whole minutes inside the configured range', () {
    expect(parseHoldMinutes('${Config.holdMin}'), Config.holdMin);
    expect(parseHoldMinutes('${Config.holdMax}'), Config.holdMax);
    expect(parseHoldMinutes(' 30 '), 30);
  });

  for (final input in [
    '',
    ' ',
    'abc',
    '15.0',
    '15,5',
    '1 5',
    '1e2',
    '0x10',
    '-5',
    '${Config.holdMin - 1}',
    '${Config.holdMax + 1}',
    '99999999999999999999',
  ]) {
    test('refuses "$input"', () => expect(parseHoldMinutes(input), isNull));
  }
}
