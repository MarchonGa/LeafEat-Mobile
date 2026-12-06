String formatIngredientName(String name, {required bool knownComposition}) {
  final trimmed = name.trim();
  if (!knownComposition) return trimmed;
  final comma = trimmed.indexOf(',');
  if (comma <= 0 || comma == trimmed.length - 1) return trimmed;
  final details = trimmed.substring(comma + 1).trim();
  if (details.isEmpty) return trimmed;
  return '${trimmed.substring(0, comma).trim()} ($details)';
}

// These are conservative name-based hints, not an allergen database.
const _terms = <String, List<String>>{
  'pork': ['porco', 'suino', 'suina', 'bacon', 'toucinho', 'banha', 'presunto', 'linguica', 'salame'],
  'milk': ['leite', 'queijo', 'manteiga', 'iogurte', 'requeijao', 'caseina', 'soro de leite'],
  'lactose': ['leite', 'queijo', 'iogurte', 'requeijao', 'lactose'],
  'egg': ['ovo', 'ovos', 'gema', 'clara'],
  'peanut': ['amendoim'],
  'soy': ['soja'],
  'wheat': ['trigo'],
  'gluten': ['trigo', 'cevada', 'centeio', 'aveia', 'gluten'],
  'crustaceans': ['camarao', 'camaroes', 'caranguejo', 'lagosta', 'siri'],
  'molluscs': ['lula', 'polvo', 'ostra', 'mexilhao'],
  'fish': ['peixe', 'sardinha', 'atum', 'salmao', 'tilapia', 'bacalhau'],
  'tree_nuts': ['castanha', 'castanhas', 'noz', 'nozes', 'amendoa', 'amendoas', 'pistache', 'avela'],
  'sesame': ['gergelim'],
  'mustard': ['mostarda'],
  'celery': ['aipo', 'salsao'],
  'lupin': ['tremoco'],
  'garlic': ['alho'],
  'onion': ['cebola'],
  'pepper': ['pimenta'],
};

String _normalize(String value) {
  var result = value.toLowerCase();
  const groups = {'a': 'áàãâä', 'e': 'éêèë', 'i': 'íìîï', 'o': 'óôõòö', 'u': 'úùûü', 'c': 'ç'};
  for (final entry in groups.entries) {
    for (final character in entry.value.split('')) {
      result = result.replaceAll(character, entry.key);
    }
  }
  return result.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}

List<String> possibleIngredientRestrictions(String name, Iterable<String> restrictions) {
  final normalized = ' ${_normalize(name)} ';
  return [
    for (final key in restrictions.toSet())
      if ((_terms[key] ?? const <String>[]).any(
        (term) => normalized.contains(' $term '),
      )) key,
  ];
}

bool isExplicitPorkIngredient(String name) {
  final base = _normalize(name.split(',').first);
  return const ['porco', 'carne de porco', 'carne suina', 'suino', 'suina', 'toucinho', 'bacon'].contains(base);
}
