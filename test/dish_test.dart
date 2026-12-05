import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/dish.dart';

void main() {
  test('maps nutrition coverage returned by API', () {
    final dish = Dish.fromJson({
      'id': 'dish-id',
      'name': 'Bowl',
      'description': 'Descrição',
      'price': 20,
      'calories': 410,
      'proteinGrams': 30,
      'carbohydrateGrams': 50,
      'fatGrams': 10,
      'fiberGrams': 8,
      'isVegan': false,
      'isLactoseFree': true,
      'hasNutritionInformation': true,
      'averageRating': 4.5,
      'reviewCount': 2,
      'images': [
        {
          'id': 'second',
          'url': 'https://images.example/second.jpg',
          'sortOrder': 1,
        },
        {
          'id': 'cover',
          'url': 'https://images.example/cover.jpg',
          'sortOrder': 0,
        },
      ],
    });

    expect(dish.hasNutritionInformation, isTrue);
    expect(dish.averageRating, 4.5);
    expect(dish.totalReviews, 2);
    expect(dish.images, hasLength(2));
    expect(dish.coverImage?.id, 'cover');
  });

  test('calculates calories from macronutrients', () {
    final calories = Dish.calculateCalories(
      proteinGrams: 30,
      carbohydrateGrams: 50,
      fatGrams: 10,
    );

    expect(calories, 410);
  });

  test('rounds fractional calorie totals to the nearest integer', () {
    final calories = Dish.calculateCalories(
      proteinGrams: 10.2,
      carbohydrateGrams: 20.1,
      fatGrams: 5.3,
    );

    expect(calories, 169);
  });
}
