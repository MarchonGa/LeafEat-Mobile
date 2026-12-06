import 'package:flutter/material.dart';
import 'photo_crop_page.dart';
import 'package:leafeat_mobile/core/nutrition/dietary_options.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/core/network/api_exception.dart';
import 'package:leafeat_mobile/core/formatters/cent_currency_formatter.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/dish.dart';
import 'package:leafeat_mobile/features/restaurant/data/nutritional_food.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_recipe.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_repository.dart';
import 'package:leafeat_mobile/features/restaurant/presentation/pages/nutritional_catalog_page.dart';
import 'package:leafeat_mobile/features/restaurant/presentation/pages/restaurant_recipes_page.dart';

class DishFormPage extends StatefulWidget {
  const DishFormPage({this.dish, super.key});

  final Dish? dish;

  @override
  State<DishFormPage> createState() => _DishFormPageState();
}

class _DishFormPageState extends State<DishFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _protein;
  late final TextEditingController _carbohydrate;
  late final TextEditingController _fat;
  late final TextEditingController _fiber;
  final List<DishRecipeSelection> _recipeComponents = [];
  final List<DishFoodSelection> _foodComponents = [];
  final List<DishImage> _existingImages = [];
  final List<_PendingDishImage> _pendingImages = [];
  final Set<String> _removedImageIds = {};
  Dish? _persistedDish;
  late bool _hasNutritionInformation;
  late bool _automaticFromRecipes;
  final Map<String, int> _dietaryDeclarations = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final dish = widget.dish;
    _persistedDish = dish;
    _existingImages.addAll(dish?.images ?? const []);
    _hasNutritionInformation = dish?.hasNutritionInformation ?? false;
    _name = TextEditingController(text: dish?.name);
    _description = TextEditingController(text: dish?.description);
    _price = TextEditingController(
      text: dish?.price.toStringAsFixed(2).replaceAll('.', ',') ?? '0,00',
    );
    _protein = TextEditingController(
      text: dish == null ? null : _format(dish.proteinGrams),
    );
    _carbohydrate = TextEditingController(
      text: dish == null ? null : _format(dish.carbohydrateGrams),
    );
    _fat = TextEditingController(
      text: dish == null ? null : _format(dish.fatGrams),
    );
    _fiber = TextEditingController(
      text: dish == null ? null : _format(dish.fiberGrams),
    );
    _automaticFromRecipes =
        dish != null &&
        (dish.recipeComponents.isNotEmpty || dish.foodComponents.isNotEmpty);
    _dietaryDeclarations.addAll(dish?.dietaryDeclarations ?? const {});
    if (dish?.isVegan == true) _dietaryDeclarations.putIfAbsent('vegan', () => 1);
    if (dish?.isLactoseFree == true) _dietaryDeclarations.putIfAbsent('lactose', () => 1);

    if (dish != null) {
      for (final component in dish.recipeComponents) {
        _recipeComponents.add(
          DishRecipeSelection(
            recipeId: component.recipeId,
            recipeName: component.recipeName,
            quantityGrams: component.quantityGrams,
            per100Grams: Nutrients(
              energyKcal: component.energyKcal,
              proteinGrams: component.proteinGrams,
              carbohydrateGrams: component.carbohydrateGrams,
              fatGrams: component.fatGrams,
              fiberGrams: component.fiberGrams,
              sodiumMilligrams: component.sodiumMilligrams,
            ),
          ),
        );
      }
      for (final component in dish.foodComponents) {
        _foodComponents.add(
          DishFoodSelection(
            nutritionalFoodId: component.nutritionalFoodId,
            foodName: component.foodName,
            preparation: component.preparation,
            quantityGrams: component.quantityGrams,
            per100Grams: Nutrients(
              energyKcal: component.energyKcal,
              proteinGrams: component.proteinGrams,
              carbohydrateGrams: component.carbohydrateGrams,
              fatGrams: component.fatGrams,
              fiberGrams: component.fiberGrams,
              sodiumMilligrams: component.sodiumMilligrams,
            ),
          ),
        );
      }
    }

    for (final controller in [_protein, _carbohydrate, _fat]) {
      controller.addListener(_updateCalories);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _description,
      _price,
      _protein,
      _carbohydrate,
      _fat,
      _fiber,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double _number(TextEditingController controller) =>
      double.parse(controller.text.replaceAll(',', '.'));

  double _numberOrZero(TextEditingController controller) =>
      double.tryParse(controller.text.replaceAll(',', '.')) ?? 0;

  int get _calculatedCalories => Dish.calculateCalories(
    proteinGrams: _numberOrZero(_protein),
    carbohydrateGrams: _numberOrZero(_carbohydrate),
    fatGrams: _numberOrZero(_fat),
  );

  Nutrients get _componentTotal => Nutrients(
    energyKcal: _sumComponents((item) => item.energyKcal),
    proteinGrams: _sumComponents((item) => item.proteinGrams),
    carbohydrateGrams: _sumComponents((item) => item.carbohydrateGrams),
    fatGrams: _sumComponents((item) => item.fatGrams),
    fiberGrams: _sumComponents((item) => item.fiberGrams),
    sodiumMilligrams: _sumComponents((item) => item.sodiumMilligrams),
  );

  double? _sumComponents(double? Function(Nutrients) selector) {
    var hasKnownValue = false;
    var total = 0.0;
    for (final component in _recipeComponents) {
      final value = selector(component.per100Grams);
      if (value == null) continue;
      hasKnownValue = true;
      total += value * component.quantityGrams / 100;
    }
    for (final component in _foodComponents) {
      final value = selector(component.per100Grams);
      if (value == null) continue;
      hasKnownValue = true;
      total += value * component.quantityGrams / 100;
    }
    return hasKnownValue ? total : null;
  }

  void _updateCalories() {
    if (mounted) setState(() {});
  }

  void _syncRecipeNutrition() {
    final total = _componentTotal;
    _protein.text = _requestNumber(total.proteinGrams);
    _carbohydrate.text = _requestNumber(total.carbohydrateGrams);
    _fat.text = _requestNumber(total.fatGrams);
    _fiber.text = _requestNumber(total.fiberGrams);
  }

  Future<void> _addRecipe() async {
    final selection = await Navigator.of(context).push<DishRecipeSelection>(
      MaterialPageRoute(
        builder: (_) => const RestaurantRecipesPage(selectionMode: true),
      ),
    );
    if (selection == null || !mounted) return;

    final index = _recipeComponents.indexWhere(
      (item) => item.recipeId == selection.recipeId,
    );
    setState(() {
      if (index < 0) {
        _recipeComponents.add(selection);
      } else {
        final existing = _recipeComponents[index];
        _recipeComponents[index] = existing.copyWith(
          quantityGrams: existing.quantityGrams + selection.quantityGrams,
        );
      }
    });
    _syncRecipeNutrition();
  }

  Future<void> _addFood() async {
    final catalogSelection = await Navigator.of(context)
        .push<NutritionalFoodSelection>(
          MaterialPageRoute(
            builder: (_) => const NutritionalCatalogPage(selectionMode: true),
          ),
        );
    if (catalogSelection == null || !mounted) return;
    final selection = DishFoodSelection.fromCatalog(catalogSelection);
    final index = _foodComponents.indexWhere(
      (item) => item.nutritionalFoodId == selection.nutritionalFoodId,
    );
    setState(() {
      if (index < 0) {
        _foodComponents.add(selection);
      } else {
        final existing = _foodComponents[index];
        _foodComponents[index] = existing.copyWith(
          quantityGrams: existing.quantityGrams + selection.quantityGrams,
        );
      }
    });
    _syncRecipeNutrition();
  }

  Future<void> _editFoodQuantity(int index) async {
    final component = _foodComponents[index];
    final controller = TextEditingController(
      text: _format(component.quantityGrams),
    );
    final quantity = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(component.foodName),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Quantidade usada no prato',
            suffixText: 'g',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.replaceAll(',', '.'),
              );
              Navigator.of(dialogContext)
                  .pop(parsed != null && parsed > 0 ? parsed : null);
            },
            child: const Text('Atualizar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null || !mounted) return;
    setState(() {
      _foodComponents[index] = component.copyWith(quantityGrams: quantity);
    });
    _syncRecipeNutrition();
  }

  Future<void> _editRecipeQuantity(int index) async {
    final component = _recipeComponents[index];
    final controller = TextEditingController(
      text: _format(component.quantityGrams),
    );
    final quantity = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(component.recipeName),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Quantidade usada no prato',
            suffixText: 'g',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(
                controller.text.replaceAll(',', '.'),
              );
              Navigator.of(dialogContext)
                  .pop(parsed != null && parsed > 0 ? parsed : null);
            },
            child: const Text('Atualizar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null || !mounted) return;
    setState(() {
      _recipeComponents[index] = component.copyWith(quantityGrams: quantity);
    });
    _syncRecipeNutrition();
  }

  void _removeRecipe(int index) {
    setState(() => _recipeComponents.removeAt(index));
    _syncRecipeNutrition();
  }

  void _removeFood(int index) {
    setState(() => _foodComponents.removeAt(index));
    _syncRecipeNutrition();
  }

  int get _imageCount => _existingImages.length + _pendingImages.length;

  Future<void> _choosePhoto() async {
    if (_imageCount >= 3 || _saving) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Escolher da galeria'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tirar uma foto'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 100,
      );
      if (picked == null) return;
      final original = await picked.readAsBytes();
      if (!mounted) return;
      final edited = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => PhotoCropPage(bytes: original)),
      );
      if (edited == null || !mounted) return;
      final compressed = await _compressPhoto(edited);
      if (!mounted) return;
      setState(() {
        _pendingImages.add(
          _PendingDishImage(
            bytes: compressed,
            fileName: 'dish-${DateTime.now().microsecondsSinceEpoch}.jpg',
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível preparar a foto. Escolha outra imagem.',
          ),
        ),
      );
    }
  }

  Future<Uint8List> _compressPhoto(Uint8List original) async {
    const attempts = [
      (width: 1800, quality: 85),
      (width: 1400, quality: 70),
      (width: 1000, quality: 55),
    ];
    Uint8List? result;
    for (final attempt in attempts) {
      result = await FlutterImageCompress.compressWithList(
        original,
        minWidth: attempt.width,
        minHeight: attempt.width,
        quality: attempt.quality,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (result.isNotEmpty && result.lengthInBytes <= 5 * 1024 * 1024) {
        return result;
      }
    }
    throw const FormatException('A foto não coube no limite de 5 MB.');
  }

  void _removeExistingPhoto(DishImage image) {
    setState(() {
      _existingImages.removeWhere((item) => item.id == image.id);
      _removedImageIds.add(image.id);
    });
  }

  Map<String, dynamic> _requestBody() => {
    'name': _name.text.trim(),
    'description': _description.text.trim(),
    'price': _number(_price),
    'proteinGrams': _hasNutritionInformation ? _number(_protein) : 0,
    'carbohydrateGrams': _hasNutritionInformation ? _number(_carbohydrate) : 0,
    'fatGrams': _hasNutritionInformation ? _number(_fat) : 0,
    'fiberGrams': _hasNutritionInformation ? _number(_fiber) : 0,
    'isVegan': _dietaryDeclarations['vegan'] == 1,
    'isLactoseFree': _dietaryDeclarations['lactose'] == 1,
    'dietaryDeclarations': _dietaryDeclarations,
    'hasNutritionInformation': _hasNutritionInformation,
    'recipeComponents': _hasNutritionInformation && _automaticFromRecipes
        ? _recipeComponents.map((item) => item.toRequestJson()).toList()
        : <Map<String, dynamic>>[],
    'foodComponents': _hasNutritionInformation && _automaticFromRecipes
        ? _foodComponents.map((item) => item.toRequestJson()).toList()
        : <Map<String, dynamic>>[],
  };

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_hasNutritionInformation &&
        _automaticFromRecipes &&
        _recipeComponents.isEmpty &&
        _foodComponents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Adicione um item personalizado ou um alimento ao prato.',
          ),
        ),
      );
      return;
    }

    final session = AppSessionScope.read(context);
    final establishmentId = session.user?.establishmentId;
    if (session.token == null || establishmentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entre como restaurante para salvar o prato.'),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final repository = RestaurantRepository(
        session.apiClient,
        session.token!,
      );
      final existing = _persistedDish;
      final dish = existing == null
          ? await repository.createDish(establishmentId, _requestBody())
          : await repository.updateDish(
              establishmentId,
              existing.id,
              _requestBody(),
            );
      _persistedDish = dish;

      for (final imageId in _removedImageIds.toList()) {
        await repository.deleteDishImage(establishmentId, dish.id, imageId);
        _removedImageIds.remove(imageId);
      }
      for (final image in _pendingImages.toList()) {
        final uploaded = await repository.uploadDishImage(
          establishmentId,
          dish.id,
          image.bytes,
          image.fileName,
        );
        _pendingImages.remove(image);
        _existingImages.add(uploaded);
      }

      final refreshed = await repository.getDish(dish.id);
      if (mounted) Navigator.of(context).pop(refreshed);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Campo obrigatório.' : null;

  String? _numeric(String? value) {
    if (_required(value) != null) return 'Campo obrigatório.';
    final number = double.tryParse(value!.replaceAll(',', '.'));
    if (number == null) return 'Informe um número válido.';
    if (number < 0) return 'O valor não pode ser negativo.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.dish != null;
    final componentTotal = _componentTotal;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Editar prato' : 'Novo prato'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(
                _saving
                    ? 'Salvando...'
                    : editing
                    ? 'Salvar alterações'
                    : 'Cadastrar prato',
              ),
            ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _field(_name, 'Nome do prato', validator: _required),
            _field(
              _description,
              'Descrição',
              validator: _required,
              maxLines: 3,
            ),
            _field(
              _price, 'Preço (R\$)', validator: _numeric, numeric: true,
              currency: true,
            ),
            _buildPhotosSection(context),
            const SizedBox(height: 8),
            Text(
              'Informações por porção',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Adicionar informações nutricionais'),
              subtitle: const Text(
                'Opcional. Pratos sem esses dados ficam fora da busca '
                'por metas nutricionais.',
              ),
              value: _hasNutritionInformation,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _hasNutritionInformation = value),
            ),
            if (!_hasNutritionInformation)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Prato ainda não metrificado'),
                  subtitle: Text(
                    'Você poderá adicionar os macros depois, editando '
                    'este prato.',
                  ),
                ),
              ),
            if (_hasNutritionInformation) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Calcular usando componentes'),
                subtitle: const Text(
                  'Use itens personalizados e/ou alimentos prontos da '
                  'TACO, informando a quantidade em gramas.',
                ),
                value: _automaticFromRecipes,
                onChanged: _saving
                    ? null
                    : (value) {
                        setState(() => _automaticFromRecipes = value);
                        if (value) _syncRecipeNutrition();
                      },
              ),
              if (_automaticFromRecipes) ...[
                Text(
                  'Composição do prato',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _saving ? null : _addRecipe,
                      icon: const Icon(Icons.menu_book_outlined),
                      label: const Text('Item personalizado'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _addFood,
                      icon: const Icon(Icons.egg_alt_outlined),
                      label: const Text('Alimento da TACO'),
                    ),
                  ],
                ),
                if (_recipeComponents.isEmpty && _foodComponents.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('Nenhum componente adicionado.'),
                      ),
                    ),
                  )
                else
                  for (var index = 0; index < _recipeComponents.length; index++)
                    Card(
                      child: ListTile(
                        onTap: () => _editRecipeQuantity(index),
                        leading: const CircleAvatar(
                          child: Icon(Icons.soup_kitchen_outlined),
                        ),
                        title: Text(_recipeComponents[index].recipeName),
                        subtitle: Text(
                          '${_format(_recipeComponents[index].quantityGrams)} g '
                          'usados no prato',
                        ),
                        trailing: IconButton(
                          tooltip: 'Remover item',
                          onPressed: () => _removeRecipe(index),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ),
                for (var index = 0; index < _foodComponents.length; index++)
                  Card(
                    child: ListTile(
                      onTap: () => _editFoodQuantity(index),
                      leading: const CircleAvatar(
                        child: Icon(Icons.egg_alt_outlined),
                      ),
                      title: Text(_foodComponents[index].foodName),
                      subtitle: Text(
                        '${_format(_foodComponents[index].quantityGrams)} g '
                        'usados no prato • TACO',
                      ),
                      trailing: IconButton(
                        tooltip: 'Remover alimento',
                        onPressed: () => _removeFood(index),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ),
                  ),
                _NutritionSummary(nutrients: componentTotal),
              ] else ...[
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_fire_department_outlined),
                    title: const Text('Calorias calculadas automaticamente'),
                    subtitle: const Text(
                      'Proteínas e carboidratos: 4 kcal/g • '
                      'Gorduras: 9 kcal/g',
                    ),
                    trailing: Text(
                      '$_calculatedCalories kcal',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _field(
                  _protein,
                  'Proteínas (g)',
                  validator: _numeric,
                  numeric: true,
                ),
                _field(
                  _carbohydrate,
                  'Carboidratos (g)',
                  validator: _numeric,
                  numeric: true,
                ),
                _field(
                  _fat,
                  'Gorduras (g)',
                  validator: _numeric,
                  numeric: true,
                ),
                _field(
                  _fiber,
                  'Fibras (g)',
                  validator: _numeric,
                  numeric: true,
                ),
              ],
            ],
            ExpansionTile(
              title: const Text('Preferências e restrições alimentares'),
              subtitle: const Text('Classifique cada condição. Não informado não significa seguro.'),
              children: [
                for (final group in dietaryGroups.entries) ...[
                  ListTile(title: Text(group.key, style: Theme.of(context).textTheme.titleMedium)),
                  for (final option in group.value.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: DropdownButtonFormField<int>(
                        initialValue: _dietaryDeclarations[option.key] ?? 0,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: option.value, border: const OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('Não informado')),
                          DropdownMenuItem(value: 1, child: Text('Compatível')),
                          DropdownMenuItem(value: 2, child: Text('Incompatível')),
                          DropdownMenuItem(value: 3, child: Text('Pode conter / contato cruzado')),
                        ],
                        onChanged: _saving ? null : (value) => setState(() => _dietaryDeclarations[option.key] = value ?? 0),
                      ),
                    ),
                ],
              ],
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required FormFieldValidator<String> validator,
    bool numeric = false,
    bool currency = false,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      keyboardType: currency
          ? TextInputType.number
          : numeric
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
      inputFormatters: currency ? const [CentCurrencyFormatter()] : null,
      maxLines: maxLines,
      validator: validator,
    ),
  );

  Widget _buildPhotosSection(BuildContext context) {
    final canAdd = _imageCount < 3 && !_saving;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fotos do prato ($_imageCount/3)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: canAdd ? _choosePhoto : null,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Adicione até 3 fotos. A primeira será a capa. Imagens '
              'grandes são compactadas automaticamente.',
            ),
            if (_imageCount == 0) ...[
              const SizedBox(height: 14),
              const SizedBox(
                height: 108,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFFE7EEE5),
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.image_outlined, size: 34),
                      SizedBox(height: 6),
                      Text('Nenhuma foto adicionada'),
                    ],
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 132,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var index = 0; index < _existingImages.length; index++)
                      _photoTile(
                        image: Image.network(
                          _existingImages[index].url,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                        isCover: index == 0,
                        onRemove: _saving
                            ? null
                            : () =>
                                  _removeExistingPhoto(_existingImages[index]),
                      ),
                    for (var index = 0; index < _pendingImages.length; index++)
                      _photoTile(
                        image: Image.memory(
                          _pendingImages[index].bytes,
                          fit: BoxFit.cover,
                        ),
                        isCover: _existingImages.isEmpty && index == 0,
                        onRemove: _saving
                            ? null
                            : () => setState(
                                () => _pendingImages.removeAt(index),
                              ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _photoTile({
    required Widget image,
    required bool isCover,
    required VoidCallback? onRemove,
  }) => Padding(
    padding: const EdgeInsets.only(right: 10),
    child: SizedBox(
      width: 132,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: const Color(0xFFE7EEE5), child: image),
            if (isCover)
              const Positioned(
                left: 8,
                bottom: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text('Capa', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filled(
                tooltip: 'Remover foto',
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 18),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PendingDishImage {
  const _PendingDishImage({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

class _NutritionSummary extends StatelessWidget {
  const _NutritionSummary({required this.nutrients});

  final Nutrients nutrients;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total nutricional do prato',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _NutrientRow(
              label: 'Calorias',
              value: '${_format(nutrients.energyKcal)} kcal',
            ),
            _NutrientRow(
              label: 'Proteínas',
              value: '${_format(nutrients.proteinGrams)} g',
            ),
            _NutrientRow(
              label: 'Carboidratos',
              value: '${_format(nutrients.carbohydrateGrams)} g',
            ),
            _NutrientRow(
              label: 'Lipídios',
              value: '${_format(nutrients.fatGrams)} g',
            ),
            _NutrientRow(
              label: 'Fibras',
              value: '${_format(nutrients.fiberGrams)} g',
              showDivider: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _NutrientRow extends StatelessWidget {
  const _NutrientRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(child: Text(label)),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1),
      ],
    );
  }
}

String _requestNumber(double? value) => (value ?? 0).toStringAsFixed(2);

String _format(double? value) {
  if (value == null) return 'não informado';
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.00$'), '')
      .replaceFirstMapped(RegExp(r'(\.[0-9])0$'), (match) => match.group(1)!)
      .replaceAll('.', ',');
}
