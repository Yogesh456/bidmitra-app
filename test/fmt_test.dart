import 'package:flutter_test/flutter_test.dart';
import 'package:bidmitra/utils.dart';

void main() {
  test('fmtDate kaam kare (details page yahi use karta hai)', () {
    expect(fmtDate(DateTime(2026, 11, 30)), isNotEmpty);
  });
  test('fmtInr kaam kare', () {
    expect(fmtInr(2450000), contains('L'));
  });
}
