import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/core/nutrition/dietary_options.dart';
import 'package:leafeat_mobile/core/nutrition/ingredient_display.dart';

void main() {
  test('preserves all qualifiers in one ingredient', () {
    expect(formatIngredientName('Porco, orelha, salgada, crua', knownComposition: true),
        'Porco (orelha, salgada, crua)');
    expect(formatIngredientName('Alho', knownComposition: true), 'Alho');
    expect(formatIngredientName('Tempero, especial', knownComposition: false),
        'Tempero, especial');
  });

  test('pork preference uses a shared canonical key', () {
    expect(dietaryKey('Sem carne suína'), 'pork');
    expect(dietaryKey('sem carne de porco'), 'pork');
    expect(dietaryLabel('pork'), 'Sem carne suína');
  });

  test('identifies possible matches without substring false positives', () {
    expect(possibleIngredientRestrictions('Porco, lombo, assado', ['pork']), ['pork']);
    expect(possibleIngredientRestrictions('Linguiça', ['pork']), ['pork']);
    expect(possibleIngredientRestrictions('Óleo, de soja', ['soy']), ['soy']);
    expect(possibleIngredientRestrictions('Camarão, cozido', ['crustaceans']), ['crustaceans']);
    expect(possibleIngredientRestrictions('Alho', ['pork']), isEmpty);
    expect(possibleIngredientRestrictions('Ovomaltine', ['egg']), isEmpty);
    expect(isExplicitPorkIngredient('Porco, lombo, assado'), isTrue);
    expect(isExplicitPorkIngredient('Linguiça'), isFalse);
  });
}
