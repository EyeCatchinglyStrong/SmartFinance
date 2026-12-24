import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/features/category_picker/category_search.dart';

void main() {
  const catalog = [
    CategorySearchItem(
      id: 'description',
      labelFa: 'خوراکی',
      description: 'خرید کیک تازه',
    ),
    CategorySearchItem(id: 'synonym', labelFa: 'شیرینی', synonyms: ['کیک']),
    CategorySearchItem(id: 'prefix', labelFa: 'کیک خانگی'),
    CategorySearchItem(id: 'exact', labelFa: 'کیک', labelEn: 'Cake'),
    CategorySearchItem(id: 'other', labelFa: 'رفت‌وآمد', synonyms: ['تاکسی']),
  ];
  Iterable<String> ids(String query) =>
      searchCategories(catalog, query).map((item) => item.id);
  test('007/T031 normalizes Arabic kaf and yeh, whitespace and ZWNJ', () {
    expect(ids('  كيك '), ['exact', 'prefix', 'synonym', 'description']);
    expect(ids('رفت و‌آمد'), ['other']);
    expect(ids(' CAKE '), ['exact']);
  });
  test('search requires every term and keeps catalog order on ties', () {
    expect(ids('شیرینی کیک'), ['synonym']);
    expect(ids('کیک تاکسی'), isEmpty);
    expect(ids('  '), catalog.map((item) => item.id));
    expect(ids('خرید تازه'), ['description']);
  });
}
