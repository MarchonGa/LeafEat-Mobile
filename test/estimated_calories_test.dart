import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/core/nutrition/estimated_calories.dart';

void main() {
  test('uses general Atwater factors', () {
    expect(estimatedCalories(proteinGrams: 20, carbohydrateGrams: 30, fatGrams: 10), 290);
    expect(estimatedCalories(proteinGrams: 0, carbohydrateGrams: 0, fatGrams: 0), 0);
  });

  test('rejects missing, negative and nonfinite inputs', () {
    for (final value in <double?>[null, -1, double.nan, double.infinity]) {
      expect(estimatedCalories(proteinGrams: value, carbohydrateGrams: 30, fatGrams: 10), isNull);
    }
  });
}
