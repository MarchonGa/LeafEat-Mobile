import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/core/config/feature_flags.dart';

void main() {
  test('keeps nutritional badges disabled', () {
    expect(FeatureFlags.nutritionalBadges, isFalse);
  });
}
