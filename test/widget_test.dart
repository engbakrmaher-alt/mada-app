import 'package:flutter_test/flutter_test.dart';
import 'package:lisan/ai.dart';
import 'package:lisan/state.dart';

void main() {
  test('week key looks like 2026-W49', () {
    expect(weekKey(DateTime(2026, 12, 2)), '2026-W49');
  });

  test('parseJson reads JSON wrapped in text', () {
    final r = parseJson('Sure!\n```json\n{"a": [1, 2]}\n```');
    expect(r['a'], [1, 2]);
  });
}
