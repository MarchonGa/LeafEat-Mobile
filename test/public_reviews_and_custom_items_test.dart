import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_recipe.dart';
import 'package:leafeat_mobile/features/review/data/public_review.dart';
import 'package:leafeat_mobile/features/restaurant/presentation/pages/recipe_form_page.dart';

void main() {
  testWidgets('editing label item restores serving values without rounding',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final recipe = RestaurantRecipe.fromJson({
      'id': 'item-1',
      'name': 'Tempero',
      'description': 'Rótulo',
      'calculationMode': 'Label',
      'finalWeightGrams': 20,
      'referenceServingGrams': 20,
      'total': {
        'energyKcal': 64,
        'proteinGrams': 1.2345,
        'carbohydrateGrams': 12.5,
        'fatGrams': 0,
      },
      'per100Grams': {'energyKcal': 320},
    });
    await tester.pumpWidget(MaterialApp(home: RecipeFormPage(recipe: recipe)));
    expect(find.text('Editar item personalizado'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Tempero'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '20,0'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '1,2345'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '12,5'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '64,0'), findsOneWidget);
  });

  testWidgets('editing catalog recipe restores ingredient and decimal display',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final recipe = RestaurantRecipe.fromJson({
      'id': 'item-2',
      'name': 'Mistura',
      'calculationMode': 'Taco',
      'finalWeightGrams': 100,
      'ingredients': [
        {
          'id': 'ingredient-1',
          'nutritionalFoodId': 1,
          'description': 'Arroz',
          'quantityGrams': 5.7,
          'per100Grams': {'energyKcal': 100},
        },
      ],
    });
    await tester.pumpWidget(MaterialApp(home: RecipeFormPage(recipe: recipe)));
    expect(find.text('Arroz'), findsOneWidget);
    expect(find.text('5,7 g • 100 kcal/100 g'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '100,0'), findsOneWidget);
  });

  test('maps public review vote summary', () {
    final review = PublicReview.fromJson({
      'id': 'review-1',
      'authorId': 'user-1',
      'authorDisplayName': 'G******',
      'establishmentId': 'establishment-1',
      'dishId': null,
      'dishName': null,
      'dishRating': 4,
      'environmentRating': 5,
      'comment': 'Boa experiência',
      'createdAt': '2026-11-18T12:00:00Z',
      'helpfulCount': 3,
      'notHelpfulCount': 1,
      'currentUserVote': 1,
      'isOwnReview': false,
    });

    expect(review.authorDisplayName, 'G******');
    expect(review.helpfulCount, 3);
    expect(review.currentUserVote, 1);
    expect(review.averageRating, 4.5);
  });

  test('maps a custom item informed by label', () {
    final item = RestaurantRecipe.fromJson({
      'id': 'item-1',
      'establishmentId': 'establishment-1',
      'name': 'Mel',
      'description': 'Produto embalado',
      'calculationMode': 'Label',
      'rawIngredientsWeightGrams': 0,
      'finalWeightGrams': 20,
      'referenceServingGrams': 20,
      'sortOrder': 3,
      'createdAt': '2026-11-18T12:00:00Z',
      'total': {'energyKcal': 64, 'carbohydrateGrams': 17},
      'per100Grams': {'energyKcal': 320, 'carbohydrateGrams': 85},
      'ingredients': <dynamic>[],
    });

    expect(item.isLabel, isTrue);
    expect(item.referenceServingGrams, 20);
    expect(item.per100Grams.energyKcal, 320);
    expect(item.ingredients, isEmpty);
    expect(item.sortOrder, 3);
  });

  test('maps recipe organizer bars and recipes', () {
    final bar = RecipeOrganizerEntry.fromJson({
      'type': 'bar',
      'id': 'bar-1',
      'name': 'Grãos',
      'sortOrder': 0,
      'recipe': null,
    });
    final recipe = RecipeOrganizerEntry.fromJson({
      'type': 'recipe',
      'id': 'item-1',
      'sortOrder': 1,
      'recipe': {
        'id': 'item-1',
        'establishmentId': 'establishment-1',
        'name': 'Arroz',
        'description': '',
        'calculationMode': 'Taco',
        'rawIngredientsWeightGrams': 100,
        'finalWeightGrams': 100,
        'sortOrder': 1,
        'createdAt': '2026-12-04T12:00:00Z',
        'total': <String, dynamic>{},
        'per100Grams': <String, dynamic>{},
        'ingredients': <dynamic>[],
      },
    });

    expect(bar.isBar, isTrue);
    expect(bar.name, 'Grãos');
    expect(recipe.isRecipe, isTrue);
    expect(recipe.recipe?.name, 'Arroz');
    expect(recipe.toReorderJson(), {'type': 'recipe', 'id': 'item-1'});
  });
}
