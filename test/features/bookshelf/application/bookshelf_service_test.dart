import 'package:book_stack/features/bookshelf/application/bookshelf_service.dart';
import 'package:book_stack/features/bookshelf/domain/bookshelf_book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bookshelf_service groups books by era with fallback bucket', () {
    final service = BookshelfService(null);

    final books = [
      const BookshelfBook(
        id: 1,
        isbn13: '9780000000001',
        title: 'A',
        authors: '作者A',
        status: 'want_to_read',
        publishYear: 1890,
        updatedAt: 1,
      ),
      const BookshelfBook(
        id: 2,
        isbn13: '9780000000002',
        title: 'B',
        authors: '作者B',
        status: 'want_to_read',
        publishYear: 1933,
        updatedAt: 2,
      ),
      const BookshelfBook(
        id: 3,
        isbn13: '9780000000003',
        title: 'C',
        authors: '作者C',
        status: 'read',
        publishYear: 2019,
        updatedAt: 3,
      ),
      const BookshelfBook(
        id: 4,
        isbn13: '9780000000004',
        title: 'D',
        authors: '作者D',
        status: 'read',
        publishYear: null,
        updatedAt: 4,
      ),
    ];

    final groups = service.groupBooks(books, BookshelfCategoryMode.era);

    expect(groups.keys, contains('1900年前'));
    expect(groups.keys, contains('1900-1949'));
    expect(groups.keys, contains('2000+'));
    expect(groups.keys, contains('未知时代'));
    expect(groups['未知时代']!.first.id, 4);
  });
}
