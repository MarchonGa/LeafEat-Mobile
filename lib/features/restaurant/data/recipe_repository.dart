import 'package:leafeat_mobile/core/network/api_client.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_recipe.dart';

class RecipeRepository {
  const RecipeRepository(this._apiClient, this._token);

  final ApiClient _apiClient;
  final String _token;

  Future<List<RestaurantRecipe>> list(String establishmentId) async {
    final data = await _apiClient.get(
      '/api/establishments/$establishmentId/recipes',
      token: _token,
    );
    return (data as List)
        .whereType<Map<String, dynamic>>()
        .map(RestaurantRecipe.fromJson)
        .toList(growable: false);
  }

  Future<List<RecipeOrganizerEntry>> listOrganization(
    String establishmentId,
  ) async {
    final data = await _apiClient.get(
      '/api/establishments/$establishmentId/recipes/organization',
      token: _token,
    );
    return (data as List)
        .whereType<Map<String, dynamic>>()
        .map(RecipeOrganizerEntry.fromJson)
        .toList(growable: false);
  }

  Future<RecipeOrganizerEntry> createBar({
    required String establishmentId,
    required String name,
  }) async {
    final data = await _apiClient.post(
      '/api/establishments/$establishmentId/recipes/bars',
      token: _token,
      body: {'name': name},
    );
    return RecipeOrganizerEntry.fromBarJson(data as Map<String, dynamic>);
  }

  Future<RecipeOrganizerEntry> renameBar({
    required String establishmentId,
    required String barId,
    required String name,
  }) async {
    final data = await _apiClient.put(
      '/api/establishments/$establishmentId/recipes/bars/$barId',
      token: _token,
      body: {'name': name},
    );
    return RecipeOrganizerEntry.fromBarJson(data as Map<String, dynamic>);
  }

  Future<void> deleteBar({
    required String establishmentId,
    required String barId,
  }) => _apiClient.delete(
    '/api/establishments/$establishmentId/recipes/bars/$barId',
    token: _token,
  );

  Future<void> reorder({
    required String establishmentId,
    required List<RecipeOrganizerEntry> items,
  }) => _apiClient.put(
    '/api/establishments/$establishmentId/recipes/organization',
    token: _token,
    body: {'items': items.map((item) => item.toReorderJson()).toList()},
  );

  Future<RestaurantRecipe> create({
    required String establishmentId,
    required String name,
    required String description,
    required String calculationMode,
    required double finalWeightGrams,
    required List<NutritionalFoodSelection> ingredients,
    List<DishRecipeSelection> compositionComponents = const [],
    Map<String, dynamic>? manualNutrition,
  }) async {
    final data = await _apiClient.post(
      '/api/establishments/$establishmentId/recipes',
      token: _token,
      body: {
        'name': name,
        'description': description,
        'calculationMode': calculationMode,
        'finalWeightGrams': finalWeightGrams,
        'ingredients': ingredients.map((item) => item.toRequestJson()).toList(),
        'manualNutrition': manualNutrition,
        'compositionComponents': compositionComponents.map((item) => item.toRequestJson()).toList(),
      },
    );
    return RestaurantRecipe.fromJson(data as Map<String, dynamic>);
  }

  Future<RestaurantRecipe> update({
    required String establishmentId,
    required String recipeId,
    required String name,
    required String description,
    required String calculationMode,
    required double finalWeightGrams,
    required List<NutritionalFoodSelection> ingredients,
    List<DishRecipeSelection> compositionComponents = const [],
    Map<String, dynamic>? manualNutrition,
  }) async {
    final data = await _apiClient.put(
      '/api/establishments/$establishmentId/recipes/$recipeId',
      token: _token,
      body: {
        'name': name,
        'description': description,
        'calculationMode': calculationMode,
        'finalWeightGrams': finalWeightGrams,
        'ingredients': ingredients.map((item) => item.toRequestJson()).toList(),
        'manualNutrition': manualNutrition,
        'compositionComponents': compositionComponents.map((item) => item.toRequestJson()).toList(),
      },
    );
    return RestaurantRecipe.fromJson(data as Map<String, dynamic>);
  }

  Future<void> delete({
    required String establishmentId,
    required String recipeId,
  }) => _apiClient.delete(
    '/api/establishments/$establishmentId/recipes/$recipeId',
    token: _token,
  );
}
