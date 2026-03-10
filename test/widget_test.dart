import 'package:flutter_test/flutter_test.dart';
import 'package:book_stack/shared/utils/isbn_utils.dart';

void main() {
  test('normalize valid isbn13', () {
    expect(IsbnUtils.normalizeToIsbn13('9787115428028'), '9787115428028');
  });

  test('convert valid isbn10 to isbn13', () {
    expect(IsbnUtils.normalizeToIsbn13('0306406152'), '9780306406157');
  });

  test('invalid isbn returns null', () {
    expect(IsbnUtils.normalizeToIsbn13('1234567890'), isNull);
  });
}
