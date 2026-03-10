class IsbnUtils {
  static String? normalizeToIsbn13(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9Xx]'), '').toUpperCase();
    if (cleaned.length == 13 && _isValidIsbn13(cleaned)) {
      return cleaned;
    }

    if (cleaned.length == 10 && _isValidIsbn10(cleaned)) {
      return _isbn10To13(cleaned);
    }

    return null;
  }

  static bool _isValidIsbn10(String isbn10) {
    var sum = 0;
    for (var i = 0; i < 10; i++) {
      final char = isbn10[i];
      final value = (i == 9 && char == 'X') ? 10 : int.tryParse(char);
      if (value == null) {
        return false;
      }
      sum += value * (10 - i);
    }
    return sum % 11 == 0;
  }

  static bool _isValidIsbn13(String isbn13) {
    var sum = 0;
    for (var i = 0; i < 13; i++) {
      final digit = int.tryParse(isbn13[i]);
      if (digit == null) {
        return false;
      }
      sum += i.isEven ? digit : digit * 3;
    }
    return sum % 10 == 0;
  }

  static String _isbn10To13(String isbn10) {
    final base = '978${isbn10.substring(0, 9)}';
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = int.parse(base[i]);
      sum += i.isEven ? digit : digit * 3;
    }
    final checkDigit = (10 - (sum % 10)) % 10;
    return '$base$checkDigit';
  }
}
