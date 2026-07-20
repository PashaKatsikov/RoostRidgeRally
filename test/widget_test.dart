// Basic smoke test for number formatting used across the game HUD.
import 'package:flutter_test/flutter_test.dart';
import 'package:roost_ridge_rally/core/format.dart';

void main() {
  test('formatNum compacts large numbers', () {
    expect(formatNum(999), '999');
    expect(formatNum(1500), '1.50K');
    expect(formatNum(2500000), '2.50M');
  });
}
