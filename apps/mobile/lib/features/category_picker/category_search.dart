class CategorySearchItem {
  const CategorySearchItem({
    required this.id,
    required this.labelFa,
    this.labelEn = '',
    this.description = '',
    this.synonyms = const [],
  });

  final String id;
  final String labelFa;
  final String labelEn;
  final String description;
  final List<String> synonyms;
}

final _categoryWhitespace = RegExp(r'[\s\u200c]+', unicode: true);

String normalizeCategorySearch(String text) => text
    .replaceAll('ي', 'ی')
    .replaceAll('ى', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll(_categoryWhitespace, ' ')
    .trim()
    .toLowerCase();

/// Preserves catalog order for an empty query and breaks equal scores by that order.
List<CategorySearchItem> searchCategories(
  Iterable<CategorySearchItem> categories,
  String query,
) {
  final normalized = normalizeCategorySearch(query);
  if (normalized.isEmpty) return categories.toList();

  final terms = normalized.split(' ');
  final matches = <({CategorySearchItem item, int rank, int index})>[];
  for (final (index, item) in categories.indexed) {
    final labels = [
      item.labelFa,
      item.labelEn,
    ].map(normalizeCategorySearch).toList();
    final synonyms = item.synonyms.map(normalizeCategorySearch).toList();
    final description = normalizeCategorySearch(item.description);
    final searchable = [...labels, ...synonyms, description].join(' ');
    if (!terms.every((term) => searchable.contains(term))) continue;

    final rank = switch (true) {
      _ when labels.contains(normalized) => 0,
      _ when labels.any((label) => label.startsWith(normalized)) => 1,
      _ when synonyms.contains(normalized) => 2,
      _ when labels.any((label) => label.contains(normalized)) => 3,
      _ when synonyms.any((synonym) => synonym.contains(normalized)) => 4,
      _ => 5,
    };
    matches.add((item: item, rank: rank, index: index));
  }
  matches.sort((left, right) {
    final rank = left.rank.compareTo(right.rank);
    return rank == 0 ? left.index.compareTo(right.index) : rank;
  });
  return matches.map((match) => match.item).toList();
}
