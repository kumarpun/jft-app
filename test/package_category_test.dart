import 'package:flutter_test/flutter_test.dart';
import 'package:jftsensei_app/models.dart';

void main() {
  test('a free exam is matched to the package selling its category', () {
    final kaigo = Package.fromJson({
      'id': 1,
      'name': 'KAIGO (JAPANESE )',
      'tests': [
        {'id': 2, 'title': 'set 1', 'category': 'KAIGO (JAPANESE )'},
      ],
    });
    expect(kaigo.inCategory('KAIGO (JAPANESE)'), isTrue);
    expect(kaigo.inCategory('Manual question'), isFalse);
    expect(kaigo.inCategory(''), isFalse);
  });

  test('a copied category is matched by its original name', () {
    final copy = Package.fromJson({'id': 1, 'linkId': 'a', 'linkName': 'JFT FULL SET', 'setCategories': ['JFT FULL SET (1 MONTH)']});
    expect(copy.inCategory('JFT FULL SET'), isTrue);
  });
}
