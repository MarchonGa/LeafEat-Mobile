import 'package:leafeat_mobile/features/restaurant/data/nutritional_food.dart';

class NutritionalFoodSelection {
  const NutritionalFoodSelection({
    required this.food,
    required this.quantityGrams,
  });

  final NutritionalFood food;
  final double quantityGrams;

  Map<String, dynamic> toRequestJson() => {
    'nutritionalFoodId': food.id,
    'quantityGrams': quantityGrams,
  };

  NutritionalFoodSelection copyWith({double? quantityGrams}) =>
      NutritionalFoodSelection(
        food: food,
        quantityGrams: quantityGrams ?? this.quantityGrams,
      );
}

class RestaurantRecipe {
  const RestaurantRecipe({
    required this.id,
    required this.establishmentId,
    required this.name,
    required this.description,
    required this.calculationMode,
    required this.rawIngredientsWeightGrams,
    required this.finalWeightGrams,
    required this.referenceServingGrams,
    required this.sortOrder,
    required this.createdAt,
    required this.total,
    required this.per100Grams,
    required this.ingredients,
    this.compositionComponents = const [],
  });

  final String id;
  final String establishmentId;
  final String name;
  final String description;
  final String calculationMode;
  final double rawIngredientsWeightGrams;
  final double finalWeightGrams;
  final double? referenceServingGrams;
  final int sortOrder;
  final DateTime createdAt;
  final Nutrients total;
  final Nutrients per100Grams;
  final List<RecipeIngredient> ingredients;
  final List<DishRecipeSelection> compositionComponents;

  bool get isLabel => calculationMode == 'Label';

  factory RestaurantRecipe.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'];
    return RestaurantRecipe(
      id: json['id']?.toString() ?? '',
      establishmentId: json['establishmentId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      calculationMode: json['calculationMode']?.toString() ?? 'Taco',
      rawIngredientsWeightGrams:
          (json['rawIngredientsWeightGrams'] as num?)?.toDouble() ?? 0,
      finalWeightGrams: (json['finalWeightGrams'] as num?)?.toDouble() ?? 0,
      referenceServingGrams: (json['referenceServingGrams'] as num?)
          ?.toDouble(),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      total: Nutrients.fromJson(
        json['total'] is Map<String, dynamic>
            ? json['total'] as Map<String, dynamic>
            : const {},
      ),
      per100Grams: Nutrients.fromJson(
        json['per100Grams'] is Map<String, dynamic>
            ? json['per100Grams'] as Map<String, dynamic>
            : const {},
      ),
      compositionComponents: (json['compositionComponents'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DishRecipeSelection.fromCompositionJson)
          .toList(growable: false),
      ingredients: rawIngredients is List
          ? rawIngredients
                .whereType<Map<String, dynamic>>()
                .map(RecipeIngredient.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

class RecipeOrganizerEntry {
  const RecipeOrganizerEntry({
    required this.type,
    required this.id,
    required this.sortOrder,
    this.name,
    this.recipe,
  });

  final String type;
  final String id;
  final int sortOrder;
  final String? name;
  final RestaurantRecipe? recipe;

  bool get isBar => type == 'bar';
  bool get isRecipe => type == 'recipe';

  factory RecipeOrganizerEntry.fromRecipe(RestaurantRecipe recipe) =>
      RecipeOrganizerEntry(
        type: 'recipe',
        id: recipe.id,
        sortOrder: recipe.sortOrder,
        recipe: recipe,
      );

  factory RecipeOrganizerEntry.fromBarJson(Map<String, dynamic> json) =>
      RecipeOrganizerEntry(
        type: 'bar',
        id: json['id']?.toString() ?? '',
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
        name: json['name']?.toString() ?? '',
      );

  factory RecipeOrganizerEntry.fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString() ?? '';
    final rawRecipe = json['recipe'];
    return RecipeOrganizerEntry(
      type: type,
      id: json['id']?.toString() ?? '',
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString(),
      recipe: type == 'recipe' && rawRecipe is Map<String, dynamic>
          ? RestaurantRecipe.fromJson(rawRecipe)
          : null,
    );
  }

  Map<String, dynamic> toReorderJson() => {'type': type, 'id': id};
}

class RecipeIngredient {
  const RecipeIngredient({
    required this.id,
    required this.nutritionalFoodId,
    required this.description,
    required this.category,
    required this.quantityGrams,
    required this.per100Grams,
    required this.contribution,
    this.preparation,
  });

  final String id;
  final int nutritionalFoodId;
  final String description;
  final String? preparation;
  final String category;
  final double quantityGrams;
  final Nutrients per100Grams;
  final Nutrients contribution;

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        id: json['id']?.toString() ?? '',
        nutritionalFoodId: (json['nutritionalFoodId'] as num?)?.toInt() ?? 0,
        description: json['description']?.toString() ?? '',
        preparation: json['preparation']?.toString(),
        category: json['category']?.toString() ?? '',
        quantityGrams: (json['quantityGrams'] as num?)?.toDouble() ?? 0,
        per100Grams: Nutrients.fromJson(
          json['per100Grams'] is Map<String, dynamic>
              ? json['per100Grams'] as Map<String, dynamic>
              : const {},
        ),
        contribution: Nutrients.fromJson(
          json['contribution'] is Map<String, dynamic>
              ? json['contribution'] as Map<String, dynamic>
              : const {},
        ),
      );
}

class DishRecipeSelection {
  const DishRecipeSelection({
    required this.recipeId,
    required this.recipeName,
    required this.quantityGrams,
    required this.per100Grams,
  });

  final String recipeId;
  final String recipeName;
  final double quantityGrams;
  final Nutrients per100Grams;

  factory DishRecipeSelection.fromCompositionJson(Map<String, dynamic> json) =>
      DishRecipeSelection(
        recipeId: json['recipeId']?.toString() ?? '',
        recipeName: json['name']?.toString() ?? '',
        quantityGrams: (json['quantityGrams'] as num?)?.toDouble() ?? 0,
        per100Grams: Nutrients.fromJson(
          json['per100Grams'] as Map<String, dynamic>? ?? const {},
        ),
      );

  factory DishRecipeSelection.fromRecipe(
    RestaurantRecipe recipe,
    double quantityGrams,
  ) => DishRecipeSelection(
    recipeId: recipe.id,
    recipeName: recipe.name,
    quantityGrams: quantityGrams,
    per100Grams: recipe.per100Grams,
  );

  DishRecipeSelection copyWith({double? quantityGrams}) => DishRecipeSelection(
    recipeId: recipeId,
    recipeName: recipeName,
    quantityGrams: quantityGrams ?? this.quantityGrams,
    per100Grams: per100Grams,
  );

  Map<String, dynamic> toRequestJson() => {
    'recipeId': recipeId,
    'quantityGrams': quantityGrams,
  };
}

class DishFoodSelection {
  const DishFoodSelection({
    required this.nutritionalFoodId,
    required this.foodName,
    required this.quantityGrams,
    required this.per100Grams,
    this.preparation,
  });

  final int nutritionalFoodId;
  final String foodName;
  final String? preparation;
  final double quantityGrams;
  final Nutrients per100Grams;

  factory DishFoodSelection.fromCatalog(NutritionalFoodSelection selection) =>
      DishFoodSelection(
        nutritionalFoodId: selection.food.id,
        foodName: selection.food.description,
        preparation: selection.food.preparation,
        quantityGrams: selection.quantityGrams,
        per100Grams: selection.food.per100Grams,
      );

  DishFoodSelection copyWith({double? quantityGrams}) => DishFoodSelection(
    nutritionalFoodId: nutritionalFoodId,
    foodName: foodName,
    preparation: preparation,
    quantityGrams: quantityGrams ?? this.quantityGrams,
    per100Grams: per100Grams,
  );

  Map<String, dynamic> toRequestJson() => {
    'nutritionalFoodId': nutritionalFoodId,
    'quantityGrams': quantityGrams,
  };
}
