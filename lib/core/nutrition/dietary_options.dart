const dietaryGroups = <String, Map<String, String>>{
  'Preferências alimentares': {
    'vegan': 'Vegano',
    'vegetarian': 'Vegetariano',
    'ovolacto': 'Ovolactovegetariano',
    'pescatarian': 'Pescetariano',
    'pork': 'Sem carne suína',
  },
  'Intolerâncias e restrições': {
    'lactose': 'Sem lactose',
    'gluten': 'Sem glúten',
    'fructose': 'Sem frutose',
  },
  'Alergias e ingredientes': {
    'milk': 'Leite e derivados',
    'egg': 'Ovos',
    'peanut': 'Amendoim',
    'soy': 'Soja',
    'wheat': 'Trigo',
    'fish': 'Peixes',
    'crustaceans': 'Crustáceos (incluindo camarão)',
    'molluscs': 'Moluscos',
    'tree_nuts': 'Castanhas e nozes',
    'sesame': 'Gergelim',
    'mustard': 'Mostarda',
    'celery': 'Aipo',
    'lupin': 'Tremoço',
    'sulfites': 'Sulfitos',
    'garlic': 'Alho',
    'onion': 'Cebola',
    'pepper': 'Pimenta',
  },
};

final dietaryLabels = [
  for (final group in dietaryGroups.values) ...group.values,
];

String dietaryKey(String value) {
  final normalized = value.trim().toLowerCase();
  const aliases = {
    'camarão': 'crustaceans', 'castanhas': 'tree_nuts',
    'glúten': 'gluten', 'leite': 'milk', 'ovo': 'egg',
    'lactose': 'lactose',
    'sem carne de porco': 'pork', 'sem porco': 'pork',
    'carne suína': 'pork', 'carne de porco': 'pork',
  };
  for (final group in dietaryGroups.values) {
    for (final entry in group.entries) {
      if (entry.key == normalized || entry.value.toLowerCase() == normalized) {
        return entry.key;
      }
    }
  }
  return aliases[normalized] ?? normalized;
}

String dietaryLabel(String value) {
  final key = dietaryKey(value);
  for (final group in dietaryGroups.values) {
    if (group.containsKey(key)) return group[key]!;
  }
  return value;
}
