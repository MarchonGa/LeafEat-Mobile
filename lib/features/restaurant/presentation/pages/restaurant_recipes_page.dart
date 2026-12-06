import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';
import 'package:leafeat_mobile/features/restaurant/data/recipe_repository.dart';
import 'package:leafeat_mobile/features/restaurant/data/restaurant_recipe.dart';
import 'package:leafeat_mobile/features/restaurant/presentation/pages/recipe_form_page.dart';

class RestaurantRecipesPage extends StatefulWidget {
  const RestaurantRecipesPage({this.selectionMode = false, super.key});

  final bool selectionMode;

  @override
  State<RestaurantRecipesPage> createState() => _RestaurantRecipesPageState();
}

class _RestaurantRecipesPageState extends State<RestaurantRecipesPage> {
  final List<RecipeOrganizerEntry> _entries = [];
  bool _started = false;
  bool _loading = true;
  bool _editing = false;
  bool _savingOrder = false;
  String? _error;
  String? _deletingId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    _load();
  }

  RecipeRepository? _repository() {
    final session = AppSessionScope.read(context);
    return session.token == null
        ? null
        : RecipeRepository(session.apiClient, session.token!);
  }

  String? _establishmentId() =>
      AppSessionScope.read(context).user?.establishmentId;

  Future<void> _load() async {
    final establishmentId = _establishmentId();
    final repository = _repository();
    if (establishmentId == null || repository == null) {
      setState(() {
        _loading = false;
        _error =
            'Entre como restaurante para consultar os itens personalizados.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await repository.listOrganization(establishmentId);
      if (!mounted) {
        return;
      }
      setState(() {
        _entries
          ..clear()
          ..addAll(items);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _create() async {
    final recipe = await Navigator.of(context).push<RestaurantRecipe>(
      MaterialPageRoute(builder: (_) => const RecipeFormPage()),
    );
    if (recipe == null || !mounted) {
      return;
    }
    setState(() => _entries.add(RecipeOrganizerEntry.fromRecipe(recipe)));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Item “${recipe.name}” salvo.')));
  }

  Future<String?> _askBarName({String initialValue = ''}) async {
    final controller = TextEditingController(text: initialValue);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          initialValue.isEmpty ? 'Novo barramento' : 'Renomear barramento',
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nome do grupo',
            hintText: 'Ex.: Grãos, massas ou carnes',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            final name = value.trim();
            if (name.isNotEmpty) {
              Navigator.of(dialogContext).pop(name);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                Navigator.of(dialogContext).pop(name);
              }
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _addBar() async {
    final name = await _askBarName();
    if (name == null || !mounted) {
      return;
    }
    final repository = _repository();
    final establishmentId = _establishmentId();
    if (repository == null || establishmentId == null) {
      return;
    }
    try {
      final bar = await repository.createBar(
        establishmentId: establishmentId,
        name: name,
      );
      if (mounted) {
        setState(() => _entries.add(bar));
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _renameBar(RecipeOrganizerEntry bar) async {
    final name = await _askBarName(initialValue: bar.name ?? '');
    if (name == null || !mounted) {
      return;
    }
    final repository = _repository();
    final establishmentId = _establishmentId();
    if (repository == null || establishmentId == null) {
      return;
    }
    try {
      final updated = await repository.renameBar(
        establishmentId: establishmentId,
        barId: bar.id,
        name: name,
      );
      if (!mounted) {
        return;
      }
      final index = _entries.indexWhere((item) => item.id == bar.id);
      if (index >= 0) {
        setState(() => _entries[index] = updated);
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _deleteBar(RecipeOrganizerEntry bar) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir barramento?'),
        content: Text(
          'O barramento “${bar.name}” será removido. Os itens abaixo dele não serão excluídos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final repository = _repository();
    final establishmentId = _establishmentId();
    if (repository == null || establishmentId == null) {
      return;
    }
    try {
      await repository.deleteBar(
        establishmentId: establishmentId,
        barId: bar.id,
      );
      if (mounted) {
        setState(() => _entries.removeWhere((item) => item.id == bar.id));
      }
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    if (_savingOrder) {
      return;
    }
    final previous = List<RecipeOrganizerEntry>.of(_entries);
    setState(() {
      final item = _entries.removeAt(oldIndex);
      _entries.insert(newIndex, item);
      _savingOrder = true;
    });
    final repository = _repository();
    final establishmentId = _establishmentId();
    if (repository == null || establishmentId == null) {
      setState(() => _savingOrder = false);
      return;
    }
    try {
      await repository.reorder(
        establishmentId: establishmentId,
        items: _entries,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _entries
          ..clear()
          ..addAll(previous);
      });
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _savingOrder = false);
      }
    }
  }

  Future<void> _deleteRecipe(RestaurantRecipe recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir item?'),
        content: Text(
          'O item “${recipe.name}” e seus ingredientes serão removidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final repository = _repository();
    final establishmentId = _establishmentId();
    if (repository == null || establishmentId == null) {
      return;
    }
    setState(() => _deletingId = recipe.id);
    try {
      await repository.delete(
        establishmentId: establishmentId,
        recipeId: recipe.id,
      );
      if (mounted) {
        setState(() => _entries.removeWhere((item) => item.id == recipe.id));
      }
    } catch (error) {
      _showError(error);
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }

  void _showError(Object error) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error.toString())));
  }

  Future<void> _selectRecipe(RestaurantRecipe recipe) async {
    final controller = TextEditingController(text: '100');
    final quantity = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(recipe.name),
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
            child: const Text('Adicionar ao prato'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (quantity == null || !mounted) {
      return;
    }
    Navigator.of(context).pop(DishRecipeSelection.fromRecipe(recipe, quantity));
  }

  Future<void> _editRecipe(RestaurantRecipe recipe) async {
    final updated = await Navigator.of(context).push<RestaurantRecipe>(
      MaterialPageRoute(builder: (_) => RecipeFormPage(recipe: recipe)),
    );
    if (updated == null || !mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Item “${updated.name}” atualizado.')),
    );
  }

  Future<void> _showDetails(RestaurantRecipe recipe) async {
    final edit = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            children: [
              Text(
                recipe.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (recipe.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(recipe.description),
              ],
              const SizedBox(height: 14),
              Text(
                recipe.isLabel
                    ? 'Dados do rótulo • Porção de referência: ${_format(recipe.referenceServingGrams)} g'
                    : 'Ingredientes: ${_format(recipe.rawIngredientsWeightGrams)} g • Peso pronto: ${_format(recipe.finalWeightGrams)} g',
              ),
              const SizedBox(height: 10),
              Card(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Valores por 100 g',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      _NutrientRow(
                        label: 'Calorias',
                        value: '${_format(recipe.per100Grams.energyKcal)} kcal',
                      ),
                      _NutrientRow(
                        label: 'Proteínas',
                        value: '${_format(recipe.per100Grams.proteinGrams)} g',
                      ),
                      _NutrientRow(
                        label: 'Carboidratos',
                        value:
                            '${_format(recipe.per100Grams.carbohydrateGrams)} g',
                      ),
                      _NutrientRow(
                        label: 'Lipídios',
                        value: '${_format(recipe.per100Grams.fatGrams)} g',
                      ),
                      _NutrientRow(
                        label: 'Fibras',
                        value: '${_format(recipe.per100Grams.fiberGrams)} g',
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Editar item'),
              ),
              if (!recipe.isLabel) ...[
                const Divider(height: 28),
                Text(
                  'Composição',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final item in recipe.compositionComponents)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.soup_kitchen_outlined),
                    title: Text(item.recipeName),
                    subtitle: const Text('Item personalizado'),
                    trailing: Text('${_format(item.quantityGrams)} g'),
                  ),
                for (final ingredient in recipe.ingredients)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.rice_bowl_outlined),
                    title: Text(ingredient.description),
                    subtitle: Text(ingredient.category),
                    trailing: Text('${_format(ingredient.quantityGrams)} g'),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
    if (edit == true && mounted) await _editRecipe(recipe);
  }

  Widget _barTile(RecipeOrganizerEntry entry, {int? index}) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey('bar-${entry.id}'),
      margin: const EdgeInsets.only(top: 14, bottom: 4),
      padding: const EdgeInsets.fromLTRB(14, 9, 8, 9),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.primary.withValues(alpha: 0.38)),
      ),
      child: Row(
        children: [
          Icon(Icons.view_agenda_outlined, size: 20, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.name ?? 'Sem nome',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          if (_editing) ...[
            IconButton(
              tooltip: 'Renomear barramento',
              onPressed: () => _renameBar(entry),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Excluir barramento',
              onPressed: () => _deleteBar(entry),
              icon: const Icon(Icons.delete_outline),
            ),
            if (index != null)
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.drag_handle),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _recipeTile(RestaurantRecipe recipe, {int? index}) {
    return Card(
      key: ValueKey('recipe-${recipe.id}'),
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: _editing
            ? null
            : () => widget.selectionMode
                  ? _selectRecipe(recipe)
                  : _showDetails(recipe),
        leading: const CircleAvatar(child: Icon(Icons.soup_kitchen_outlined)),
        title: Text(recipe.name),
        subtitle: Text(
          recipe.isLabel
              ? 'Rótulo • ${_format(recipe.referenceServingGrams)} g por porção • ${_format(recipe.per100Grams.energyKcal)} kcal/100 g'
              : '${recipe.ingredients.length + recipe.compositionComponents.length} ingredientes • ${_format(recipe.finalWeightGrams)} g prontos • ${_format(recipe.per100Grams.energyKcal)} kcal/100 g',
        ),
        trailing: widget.selectionMode
            ? const Icon(Icons.add_circle_outline)
            : _deletingId == recipe.id
            ? const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : _editing && index != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Excluir item',
                    onPressed: () => _deleteRecipe(recipe),
                    icon: const Icon(Icons.delete_outline),
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                ],
              )
            : IconButton(
                tooltip: 'Excluir item',
                onPressed: () => _deleteRecipe(recipe),
                icon: const Icon(Icons.delete_outline),
              ),
      ),
    );
  }

  Widget _entryTile(RecipeOrganizerEntry entry, {int? index}) {
    if (entry.isBar) {
      return _barTile(entry, index: index);
    }
    final recipe = entry.recipe;
    return recipe == null
        ? SizedBox.shrink(key: ValueKey('unknown-${entry.id}'))
        : _recipeTile(recipe, index: index);
  }

  Widget _emptyOrError() {
    if (_error != null) {
      return Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: ListTile(
          leading: const Icon(Icons.error_outline),
          title: Text(_error!),
          trailing: IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ),
      );
    }
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.menu_book_outlined, size: 48),
            SizedBox(height: 10),
            Text('Nenhum item personalizado cadastrado.'),
          ],
        ),
      ),
    );
  }

  Widget _intro() => Text(
    widget.selectionMode
        ? 'Escolha um item e informe quantos gramas serão usados no prato.'
        : _editing
        ? 'Segure as três faixas e arraste. Cada barramento organiza os itens posicionados abaixo dele.'
        : 'Cadastre itens reutilizáveis e organize-os em barramentos privados para o restaurante.',
    style: Theme.of(context).textTheme.bodyLarge,
  );

  Widget _normalList() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          _intro(),
          const SizedBox(height: 12),
          if (_error != null || _entries.isEmpty)
            _emptyOrError()
          else
            for (final entry in _entries) _entryTile(entry),
        ],
      ),
    );
  }

  Widget _organizer() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _intro(),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _savingOrder ? null : _addBar,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar barramento'),
              ),
              if (_savingOrder) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
        Expanded(
          child: _error != null || _entries.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  children: [_emptyOrError()],
                )
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: _entries.length,
                  onReorderItem: _reorder,
                  itemBuilder: (context, index) =>
                      _entryTile(_entries[index], index: index),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.selectionMode
              ? 'Escolher item'
              : _editing
              ? 'Organizar itens'
              : 'Itens personalizados',
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          if (!widget.selectionMode)
            IconButton(
              tooltip: _editing ? 'Concluir organização' : 'Organizar itens',
              onPressed: _loading || _savingOrder
                  ? null
                  : () => setState(() => _editing = !_editing),
              icon: Icon(_editing ? Icons.check : Icons.edit_outlined),
            ),
          IconButton(
            tooltip: 'Atualizar itens',
            onPressed: _loading || _savingOrder ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading && _entries.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _editing
          ? _organizer()
          : _normalList(),
      floatingActionButton: widget.selectionMode || _editing
          ? null
          : FloatingActionButton.extended(
              onPressed: _loading ? null : _create,
              icon: const Icon(Icons.add),
              label: const Text('Novo item'),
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

String _format(double? value) {
  if (value == null) {
    return 'não informado';
  }
  if (value != 0 && value.abs() <= 0.0001) {
    return 'traço';
  }
  return value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.00$'), '')
      .replaceFirstMapped(RegExp(r'(\.[0-9])0$'), (match) => match.group(1)!)
      .replaceAll('.', ',');
}
