import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/restaurant_classification.dart';

void main() {
  test('encodes and restores restaurant classifications', () {
    final category = RestaurantClassification.encode(
      dietaryProfile: '100% vegano',
      cuisineTypes: const ['Pizzaria', 'Saudável'],
      additionalCategory: 'Nordestina',
    );

    expect(category, '100% vegano • Pizzaria • Saudável • Nordestina');
    expect(
      RestaurantClassification.selectedFrom(
        category,
        RestaurantClassification.cuisineTypes,
      ),
      {'Pizzaria', 'Saudável'},
    );
    expect(
      RestaurantClassification.additionalFrom(category),
      'Nordestina',
    );
  });

  test('classification matching ignores accents and letter case', () {
    expect(
      RestaurantClassification.contains(
        'Cardápio misto • Saudável',
        'saudavel',
      ),
      isTrue,
    );
  });
}
