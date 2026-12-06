/// General Atwater factors. This is an estimate, not a laboratory measurement.
double? estimatedCalories({
  required double? proteinGrams,
  required double? carbohydrateGrams,
  required double? fatGrams,
}) {
  final values = [proteinGrams, carbohydrateGrams, fatGrams];
  if (values.any((value) => value == null || !value.isFinite || value < 0)) {
    return null;
  }
  final result = 4 * proteinGrams! + 4 * carbohydrateGrams! + 9 * fatGrams!;
  return result.isFinite ? result : null;
}
