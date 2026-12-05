class RestaurantClassification {
  const RestaurantClassification._();

  static const dietaryProfiles = <String>[
    'Cardápio misto',
    '100% vegano',
    '100% vegetariano',
    'Foco em carnes',
  ];

  static const cuisineTypes = <String>[
    'Brasileira',
    'Saudável',
    'Pizzaria',
    'Churrascaria',
    'Hamburgueria',
    'Cafeteria',
    'Padaria',
    'Italiana',
    'Japonesa',
    'Sobremesas',
  ];

  static String encode({
    required String dietaryProfile,
    required Iterable<String> cuisineTypes,
    String? additionalCategory,
  }) {
    final values = <String>[
      dietaryProfile,
      ...cuisineTypes,
      if (additionalCategory != null && additionalCategory.trim().isNotEmpty)
        additionalCategory.trim(),
    ];
    return values.toSet().join(' • ');
  }

  static Set<String> selectedFrom(String? category, Iterable<String> options) {
    final normalized = _normalize(category ?? '');
    return options
        .where((option) => normalized.contains(_normalize(option)))
        .toSet();
  }

  static String additionalFrom(String? category) {
    if (category == null || category.trim().isEmpty) return '';
    final known = {...dietaryProfiles, ...cuisineTypes}
        .map(_normalize)
        .toSet();
    return category
        .split(RegExp(r'\s*[•,;|]\s*'))
        .where((part) => part.trim().isNotEmpty)
        .where((part) => !known.contains(_normalize(part)))
        .join(' • ');
  }

  static bool contains(String category, String value) =>
      _normalize(category).contains(_normalize(value));

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .trim();
}
