import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_recipe.dart';

void main() {
  test('reads nested components and preserves their identity and quantity', () {
    final recipe = RestaurantRecipe.fromJson({
      'id': 'parent',
      'compositionComponents': [
        {
          'recipeId': 'child',
          'name': 'Orégano',
          'quantityGrams': 5.7,
          'per100Grams': {'proteinGrams': 20},
        },
      ],
    });
    final item = recipe.compositionComponents.single;
    expect(item.recipeName, 'Orégano');
    expect(item.per100Grams.proteinGrams, 20);
    expect(item.toRequestJson(), {'recipeId': 'child', 'quantityGrams': 5.7});
    expect(item.copyWith(quantityGrams: 10).quantityGrams, 10);
  });

  test('legacy recipes without composition still deserialize', () {
    expect(RestaurantRecipe.fromJson({'id': 'old'}).compositionComponents, isEmpty);
  });
}
