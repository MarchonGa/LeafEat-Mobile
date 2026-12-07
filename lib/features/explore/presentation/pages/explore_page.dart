import 'dart:async';

import 'package:flutter/material.dart';
import 'photo_gallery_page.dart';
import 'package:leafeat_mobile/core/nutrition/dietary_options.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/core/config/feature_flags.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';
import 'package:leafeat_mobile/features/customer/data/food_preferences.dart';
import 'package:leafeat_mobile/features/customer/data/customer_repository.dart';
import 'package:leafeat_mobile/core/network/api_exception.dart';
import 'package:leafeat_mobile/features/establishments/data/dish_search_result.dart';
import 'package:leafeat_mobile/features/establishments/data/establishments_repository.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/dish.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/establishment.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/restaurant_classification.dart';
import 'package:leafeat_mobile/features/explore/presentation/pages/establishment_detail_page.dart';
import 'package:leafeat_mobile/features/explore/presentation/widgets/badge_chip.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _formKey = GlobalKey<FormState>();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbohydrateController = TextEditingController();
  final _fatController = TextEditingController();
  final _restaurantQueryController = TextEditingController();

  List<DishSearchResult>? _results;
  List<Establishment>? _restaurantResults;
  FoodPreferences? _appliedPreferences;
  bool _vegan = false;
  bool _lactoseFree = false;
  bool _withPhoto = false;
  _ExploreMode _mode = _ExploreMode.dishes;
  final Set<String> _restaurantDietaryProfiles = {};
  final Set<String> _restaurantCuisineTypes = {};
  bool _loading = false;
  String? _error;
  _NutritionTarget? _lastTarget;
  Set<String> _lastRestrictions = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = AppSessionScope.maybeRead(context);
    final preferences = session?.foodPreferences;
    if (preferences == null || preferences == _appliedPreferences) return;
    _appliedPreferences = preferences;
    _vegan = preferences.vegan;
    _lactoseFree = preferences.lactoseFree;
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbohydrateController.dispose();
    _fatController.dispose();
    _restaurantQueryController.dispose();
    super.dispose();
  }

  double? _numberOf(TextEditingController controller) {
    final value = controller.text.trim().replaceAll(',', '.');
    return value.isEmpty ? null : double.tryParse(value);
  }

  String? _validateNumber(String? value) {
    final normalized = value?.trim().replaceAll(',', '.') ?? '';
    if (normalized.isEmpty) return null;
    final number = double.tryParse(normalized);
    if (number == null || !number.isFinite || number <= 0) return 'Use um valor maior que zero';
    return null;
  }

  Future<void> _search() async {
    if (!_formKey.currentState!.validate()) return;
    final target = _NutritionTarget(
      calories: _numberOf(_caloriesController)?.round(),
      proteinGrams: _numberOf(_proteinController),
      carbohydrateGrams: _numberOf(_carbohydrateController),
      fatGrams: _numberOf(_fatController),
    );
    if (!target.hasAnyValue) {
      setState(
        () => _error = 'Informe ao menos uma meta: calorias, proteínas, carboidratos ou lipídios.',
      );
      return;
    }

    final session = AppSessionScope.maybeRead(context);
    if (session == null) {
      setState(
        () => _error = 'Não foi possível acessar a configuração da API.',
      );
      return;
    }

    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _results = null;
      _lastTarget = target;
    });
    try {
      // Refresh saved restrictions before every customer search. Never
      // silently fall back to unrestricted recommendations on failure.
      final token = session.token;
      final preferences = session.mode == UserMode.customer
          ? await CustomerRepository(session.apiClient, token!).foodPreferences()
          : null;
      final restrictions = {
        ...?preferences?.dietaryRestrictions.map(dietaryKey),
        if (_vegan || preferences?.vegan == true) 'vegan',
        if (_lactoseFree || preferences?.lactoseFree == true) 'lactose',
      };
      if (!mounted) return;
      if (preferences != null) session.setFoodPreferences(preferences);
      setState(() => _lastRestrictions = restrictions);
      final results = await EstablishmentsRepository(session.apiClient)
          .searchDishes(
            calories: target.calories,
            proteinGrams: target.proteinGrams,
            carbohydrateGrams: target.carbohydrateGrams,
            fatGrams: target.fatGrams,
            vegan: restrictions.contains('vegan'),
            lactoseFree: restrictions.contains('lactose'),
            dietaryRestrictions: restrictions.toList(),
            withPhoto: _withPhoto,
          );
      if (mounted) setState(() => _results = results.where((result) =>
          (!_withPhoto || result.dish.coverImage != null) &&
          restrictions.every((key) => result.dish.dietaryDeclarations[key] == 1)).toList());
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Não foi possível verificar os filtros ou buscar os pratos. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _searchRestaurants() async {
    final session = AppSessionScope.maybeRead(context);
    if (session == null) {
      setState(
        () => _error = 'Não foi possível acessar a configuração da API.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = _restaurantQueryController.text.trim().toLowerCase();
      final all = await EstablishmentsRepository(session.apiClient).list();
      final filtered =
          all
              .where((establishment) {
                final matchesQuery =
                    query.isEmpty ||
                    establishment.name.toLowerCase().contains(query) ||
                    establishment.category.toLowerCase().contains(query);
                final matchesProfile =
                    _restaurantDietaryProfiles.isEmpty ||
                    _restaurantDietaryProfiles.any(
                      (profile) => RestaurantClassification.contains(
                        establishment.category,
                        profile,
                      ),
                    );
                final matchesCuisine =
                    _restaurantCuisineTypes.isEmpty ||
                    _restaurantCuisineTypes.any(
                      (type) => RestaurantClassification.contains(
                        establishment.category,
                        type,
                      ),
                    );
                return matchesQuery && matchesProfile && matchesCuisine;
              })
              .toList(growable: false)
            ..sort((first, second) => first.name.compareTo(second.name));
      if (mounted) setState(() => _restaurantResults = filtered);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Não foi possível buscar os restaurantes. Tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showDishFilters() async {
    var vegan = _vegan;
    var lactoseFree = _lactoseFree;
    var withPhoto = _withPhoto;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => _FilterSheet(
          title: 'Filtros dos pratos',
          description: 'Filtros adicionais. As restrições salvas no perfil do cliente continuam sendo aplicadas.',
          children: [
            CheckboxListTile(
              value: vegan,
              title: const Text('Vegano'),
              onChanged: (value) => setSheetState(() => vegan = value ?? false),
            ),
            CheckboxListTile(
              value: lactoseFree,
              title: const Text('Sem lactose'),
              onChanged: (value) =>
                  setSheetState(() => lactoseFree = value ?? false),
            ),
            CheckboxListTile(
              value: withPhoto,
              title: const Text('Somente pratos com foto'),
              onChanged: (value) =>
                  setSheetState(() => withPhoto = value ?? false),
            ),
          ],
          onClear: () => setSheetState(() {
            vegan = false;
            lactoseFree = false;
            withPhoto = false;
          }),
          onApply: () {
            setState(() {
              _vegan = vegan;
              _lactoseFree = lactoseFree;
              if (_withPhoto != withPhoto) _results = null;
              _withPhoto = withPhoto;
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Future<void> _showRestaurantFilters() async {
    final profiles = {..._restaurantDietaryProfiles};
    final cuisines = {..._restaurantCuisineTypes};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => _FilterSheet(
          title: 'Filtros dos restaurantes',
          description:
              'Dentro de cada grupo, basta o restaurante atender a uma opção.',
          children: [
            const _FilterGroupTitle('Perfil do cardápio'),
            ...RestaurantClassification.dietaryProfiles.map(
              (item) => CheckboxListTile(
                value: profiles.contains(item),
                title: Text(item),
                onChanged: (selected) => setSheetState(
                  () => selected == true
                      ? profiles.add(item)
                      : profiles.remove(item),
                ),
              ),
            ),
            const _FilterGroupTitle('Tipo de cozinha'),
            ...RestaurantClassification.cuisineTypes.map(
              (item) => CheckboxListTile(
                value: cuisines.contains(item),
                title: Text(item),
                onChanged: (selected) => setSheetState(
                  () => selected == true
                      ? cuisines.add(item)
                      : cuisines.remove(item),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Informações autodeclaradas pelos estabelecimentos.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
          ],
          onClear: () => setSheetState(() {
            profiles.clear();
            cuisines.clear();
          }),
          onApply: () {
            setState(() {
              _restaurantDietaryProfiles
                ..clear()
                ..addAll(profiles);
              _restaurantCuisineTypes
                ..clear()
                ..addAll(cuisines);
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeFilterCount = _mode == _ExploreMode.dishes
        ? (_vegan ? 1 : 0) + (_lactoseFree ? 1 : 0) + (_withPhoto ? 1 : 0)
        : _restaurantDietaryProfiles.length + _restaurantCuisineTypes.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explorar'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<_ExploreMode>(
              segments: const [
                ButtonSegment(
                  value: _ExploreMode.dishes,
                  icon: Icon(Icons.restaurant_menu),
                  label: Text('Pratos'),
                ),
                ButtonSegment(
                  value: _ExploreMode.restaurants,
                  icon: Icon(Icons.storefront_outlined),
                  label: Text('Restaurantes'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) => setState(() {
                _mode = selection.first;
                _error = null;
              }),
            ),
            const SizedBox(height: 16),
            if (_mode == _ExploreMode.dishes)
              _buildDishSearchForm()
            else
              _buildRestaurantSearchForm(),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : (_mode == _ExploreMode.dishes
                            ? _showDishFilters
                            : _showRestaurantFilters),
                  icon: const Icon(Icons.tune),
                  label: Text(
                    activeFilterCount == 0
                        ? 'Filtros'
                        : 'Filtros ($activeFilterCount)',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _loading
                        ? null
                        : (_mode == _ExploreMode.dishes
                              ? _search
                              : _searchRestaurants),
                    icon: const Icon(Icons.search),
                    label: Text(
                      _mode == _ExploreMode.dishes
                          ? 'Buscar melhores pratos'
                          : 'Buscar restaurantes',
                    ),
                  ),
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 20),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(_error!),
                ),
              ),
            ],
            const SizedBox(height: 24),
            if (_mode == _ExploreMode.dishes)
              _buildResults(context)
            else
              _buildRestaurantResults(context),
          ],
        ),
      ),
    );
  }

  Widget _buildDishSearchForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Qual meta você quer atingir?',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const Text(
        'Preencha apenas o que importa para você. Os resultados serão '
        'ordenados pelo prato mais próximo da sua meta.',
      ),
      const SizedBox(height: 20),
      Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final fieldWidth = constraints.maxWidth >= 520
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _TargetField(
                  width: fieldWidth,
                  controller: _caloriesController,
                  label: 'Calorias',
                  suffix: 'kcal',
                  icon: Icons.local_fire_department_outlined,
                  validator: _validateNumber,
                  decimal: false,
                  onSubmitted: (_) => _search(),
                ),
                _TargetField(
                  width: fieldWidth,
                  controller: _proteinController,
                  label: 'Proteínas',
                  suffix: 'g',
                  icon: Icons.fitness_center,
                  validator: _validateNumber,
                  onSubmitted: (_) => _search(),
                ),
                _TargetField(
                  width: fieldWidth,
                  controller: _carbohydrateController,
                  label: 'Carboidratos',
                  suffix: 'g',
                  icon: Icons.grain,
                  validator: _validateNumber,
                  onSubmitted: (_) => _search(),
                ),
                _TargetField(
                  width: fieldWidth,
                  controller: _fatController,
                  label: 'Lipídios',
                  suffix: 'g',
                  icon: Icons.opacity_outlined,
                  validator: _validateNumber,
                  onSubmitted: (_) => _search(),
                ),
              ],
            );
          },
        ),
      ),
    ],
  );

  Widget _buildRestaurantSearchForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Encontre um restaurante',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      const Text(
        'Busque pelo nome ou use filtros de cardápio e tipo de cozinha.',
      ),
      const SizedBox(height: 20),
      TextField(
        controller: _restaurantQueryController,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _searchRestaurants(),
        decoration: const InputDecoration(
          labelText: 'Nome do restaurante',
          hintText: 'Ex.: Sabor Natural',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
      ),
    ],
  );

  Widget _buildRestaurantResults(BuildContext context) {
    final results = _restaurantResults;
    if (results == null) {
      return const _RestaurantSearchEmptyState();
    }
    if (results.isEmpty) {
      return const _NoRestaurantResults();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${results.length} restaurantes encontrados',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        ...results.map((item) => _RestaurantCard(establishment: item)),
      ],
    );
  }

  Widget _buildResults(BuildContext context) {
    final results = _results;
    if (results == null) return const _SearchEmptyState();
    if (results.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 28),
        child: Column(
          children: [
            Icon(Icons.search_off, size: 56),
            SizedBox(height: 12),
            Text('Nenhum prato com informações nutricionais e compatibilidade declarada para os filtros foi encontrado.'),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${results.length} restaurantes com os pratos mais próximos',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        const Text('O primeiro resultado é o que mais se aproxima da meta.'),
        const SizedBox(height: 14),
        ...results.map(
          (result) => _ResultCard(
            key: ValueKey(result.dish.id),
            result: result,
            target: _lastTarget!,
            restrictions: _lastRestrictions,
          ),
        ),
      ],
    );
  }
}

enum _ExploreMode { dishes, restaurants }

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({
    required this.title,
    required this.description,
    required this.children,
    required this.onClear,
    required this.onApply,
  });

  final String title;
  final String description;
  final List<Widget> children;
  final VoidCallback onClear;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .72,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(description),
            const SizedBox(height: 12),
            Expanded(child: ListView(children: children)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onClear,
                    child: const Text('Limpar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: onApply,
                    child: const Text('Aplicar filtros'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _FilterGroupTitle extends StatelessWidget {
  const _FilterGroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _RestaurantSearchEmptyState extends StatelessWidget {
  const _RestaurantSearchEmptyState();

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.storefront_outlined, size: 52),
          SizedBox(height: 12),
          Text(
            'Busque restaurantes por nome ou perfil',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6),
          Text(
            'Use os filtros para encontrar, por exemplo, pizzarias ou '
            'estabelecimentos com cardápio 100% vegano.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _NoRestaurantResults extends StatelessWidget {
  const _NoRestaurantResults();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        Icon(Icons.search_off, size: 56),
        SizedBox(height: 12),
        Text('Nenhum restaurante corresponde à busca.'),
      ],
    ),
  );
}

class _RestaurantCard extends StatelessWidget {
  const _RestaurantCard({required this.establishment});

  final Establishment establishment;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EstablishmentDetailPage(establishment: establishment),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              child: Icon(Icons.restaurant),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    establishment.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(establishment.category),
                  const SizedBox(height: 6),
                  Text(
                    establishment.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Informação autodeclarada pelo estabelecimento.',
                    style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}

class _TargetField extends StatelessWidget {
  const _TargetField({
    required this.width,
    required this.controller,
    required this.label,
    required this.suffix,
    required this.icon,
    required this.validator,
    required this.onSubmitted,
    this.decimal = true,
  });

  final double width;
  final TextEditingController controller;
  final String label;
  final String suffix;
  final IconData icon;
  final FormFieldValidator<String> validator;
  final ValueChanged<String> onSubmitted;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        textInputAction: TextInputAction.next,
        validator: validator,
        onFieldSubmitted: onSubmitted,
        decoration: InputDecoration(
          labelText: label,
          suffixText: suffix,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState();

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.restaurant_menu, size: 52),
            SizedBox(height: 12),
            Text(
              'Os restaurantes aparecerão depois da busca',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 6),
            Text(
              'Exemplo: preencha somente 30 g em proteínas para encontrar o '
              'prato que mais se aproxima desse valor.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatefulWidget {
  const _ResultCard({required this.result, required this.target, required this.restrictions, super.key});

  final DishSearchResult result;
  final _NutritionTarget target;
  final Set<String> restrictions;

  @override
  State<_ResultCard> createState() => _ResultCardState();
}

class _ResultCardState extends State<_ResultCard> {
  final _pageController = PageController();
  Timer? _timer;
  int _photoIndex = 0;

  List<DishImage> get _photos {
    final photos = widget.result.dish.images
        .where((image) => image.url.isNotEmpty)
        .toList(growable: false);
    return [...photos]
      ..sort((first, second) => first.sortOrder.compareTo(second.sortOrder));
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _ResultCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousPhotos = oldWidget.result.dish.images
        .map((image) => '${image.id}:${image.sortOrder}')
        .join(',');
    final currentPhotos = widget.result.dish.images
        .map((image) => '${image.id}:${image.sortOrder}')
        .join(',');
    if (previousPhotos == currentPhotos) return;
    _photoIndex = 0;
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_pageController.hasClients) _pageController.jumpToPage(0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_photos.length <= 1) return;
    _timer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _showPhoto(_photoIndex + 1, restartTimer: false),
    );
  }

  void _showPhoto(int index, {bool restartTimer = true}) {
    final count = _photos.length;
    if (count <= 1 || !_pageController.hasClients) return;
    final target = (index % count + count) % count;
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    if (restartTimer) _startTimer();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final target = widget.target;
    final establishment = result.establishment;
    final dish = result.dish;
    final photos = _photos;
    final exactColor = Colors.green.shade600;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: result.isExactMatch
            ? [
                BoxShadow(
                  color: exactColor.withValues(alpha: 0.36),
                  blurRadius: 20,
                  spreadRadius: 3,
                ),
              ]
            : const [],
      ),
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: result.isExactMatch
                ? exactColor
                : Theme.of(context).colorScheme.outlineVariant,
            width: result.isExactMatch ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  EstablishmentDetailPage(
                    establishment: establishment,
                    selectedDish: dish,
                    searchRestrictions: widget.restrictions,
                    nutritionTargets: {
                      if (target.calories != null) 'calories': target.calories!.toDouble(),
                      if (target.proteinGrams != null) 'protein': target.proteinGrams!,
                      if (target.carbohydrateGrams != null) 'carbohydrate': target.carbohydrateGrams!,
                      if (target.fatGrams != null) 'fat': target.fatGrams!,
                    },
                  ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      child: Icon(Icons.restaurant),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            establishment.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            '${establishment.category} • '
                            '${_formatDistance(establishment.distanceKm)}',
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                const SizedBox(height: 14),
                _DishPhotoCarousel(
                  photos: photos,
                  controller: _pageController,
                  currentIndex: _photoIndex,
                  onChanged: (index) {
                    if (!mounted) return;
                    setState(() => _photoIndex = index);
                    _startTimer();
                  },
                  onPrevious: () => _showPhoto(_photoIndex - 1),
                  onNext: () => _showPhoto(_photoIndex + 1),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        dish.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (FeatureFlags.nutritionalBadges)
                      BadgeChip(badge: establishment.badge),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (target.calories != null)
                      _NutrientChip(
                        label: 'Calorias',
                        value: '${dish.calories} kcal',
                        exact: dish.calories == target.calories,
                        difference: (dish.calories - target.calories!).toDouble(),
                        unit: 'kcal',
                      ),
                    if (target.proteinGrams != null)
                      _NutrientChip(
                        label: 'Proteínas',
                        value: '${_formatNumber(dish.proteinGrams)} g',
                        exact: _same(dish.proteinGrams, target.proteinGrams!),
                        difference: (dish.proteinGrams - target.proteinGrams!).toDouble(),
                        unit: 'g',
                      ),
                    if (target.carbohydrateGrams != null)
                      _NutrientChip(
                        label: 'Carboidratos',
                        value: '${_formatNumber(dish.carbohydrateGrams)} g',
                        exact: _same(
                          dish.carbohydrateGrams,
                          target.carbohydrateGrams!,
                        ),
                        difference: (dish.carbohydrateGrams - target.carbohydrateGrams!).toDouble(),
                        unit: 'g',
                      ),
                    if (target.fatGrams != null)
                      _NutrientChip(
                        label: 'Lipídios',
                        value: '${_formatNumber(dish.fatGrams)} g',
                        exact: _same(dish.fatGrams, target.fatGrams!),
                        difference: (dish.fatGrams - target.fatGrams!).toDouble(),
                        unit: 'g',
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      result.isExactMatch
                          ? Icons.check_circle
                          : Icons.near_me_outlined,
                      color: result.isExactMatch ? exactColor : null,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        result.isExactMatch
                            ? 'Este prato bate exatamente a sua meta'
                            : '${(result.matchScore * 100).toStringAsFixed(0)}% '
                                  'de diferença média',
                        style: TextStyle(
                          color: result.isExactMatch ? exactColor : null,
                          fontWeight: result.isExactMatch
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static bool _same(double first, double second) =>
      (first - second).abs() <= 0.01;

  static String _formatNumber(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  static String _formatDistance(double distanceKm) => distanceKm < 1
      ? '${(distanceKm * 1000).round()} m'
      : '${distanceKm.toStringAsFixed(1)} km';
}

class _DishPhotoCarousel extends StatelessWidget {
  const _DishPhotoCarousel({
    required this.photos,
    required this.controller,
    required this.currentIndex,
    required this.onChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final List<DishImage> photos;
  final PageController controller;
  final int currentIndex;
  final ValueChanged<int> onChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) {
      return const SizedBox(
        height: 170,
        width: double.infinity,
        child: ColoredBox(
          color: Color(0xFFE7EEE5),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_outlined, size: 44),
              SizedBox(height: 6),
              Text('Prato sem foto'),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 190,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: controller,
            itemCount: photos.length,
            onPageChanged: onChanged,
            itemBuilder: (context, index) => GestureDetector(onTap: () => openDishGallery(context, photos, index), child: Image.network(
              photos[index].url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Color(0xFFE7EEE5),
                child: Center(
                  child: Icon(Icons.broken_image_outlined, size: 44),
                ),
              ),
            )),
          ),
          if (photos.length > 1) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: _CarouselArrow(
                tooltip: 'Foto anterior',
                icon: Icons.chevron_left,
                onPressed: onPrevious,
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: _CarouselArrow(
                tooltip: 'Próxima foto',
                icon: Icons.chevron_right,
                onPressed: onNext,
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var index = 0; index < photos.length; index++)
                      Container(
                        width: index == currentIndex ? 18 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: index == currentIndex
                              ? Colors.white
                              : Colors.white60,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 3),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CarouselArrow extends StatelessWidget {
  const _CarouselArrow({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: IconButton.filled(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
    ),
  );
}

class _NutrientChip extends StatelessWidget {
  const _NutrientChip({
    required this.label,
    required this.value,
    required this.exact,
    required this.difference,
    required this.unit,
  });

  final String label;
  final String value;
  final bool exact;
  final double difference;
  final String unit;
  bool get above => difference > 0;

  @override
  Widget build(BuildContext context) {
    final color = exact ? Colors.green.shade700 : null;
    return Chip(
      avatar: Icon(exact ? Icons.check : above ? Icons.arrow_upward : Icons.arrow_downward, size: 17, color: color),
      label: Text('$label: $value${exact ? "" : " (${above ? '+' : '−'}${difference.abs().toStringAsFixed(unit == 'kcal' ? 0 : 1).replaceAll('.', ',')} $unit)"}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      side: exact ? BorderSide(color: color!) : null,
    );
  }
}

class _NutritionTarget {
  const _NutritionTarget({
    this.calories,
    this.proteinGrams,
    this.carbohydrateGrams,
    this.fatGrams,
  });

  final int? calories;
  final double? proteinGrams;
  final double? carbohydrateGrams;
  final double? fatGrams;

  bool get hasAnyValue =>
      calories != null ||
      proteinGrams != null ||
      carbohydrateGrams != null ||
      fatGrams != null;
}
