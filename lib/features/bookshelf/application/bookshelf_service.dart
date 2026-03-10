import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:book_stack/features/bookshelf/domain/bookshelf_book.dart';

class BookshelfService {
  BookshelfService(this._bookRepository);

  final BookRepository? _bookRepository;

  Future<List<BookshelfBook>> listBooks() async {
    final rows = await _requireRepository().listBookshelfBooks();
    return rows
        .map(
          (row) => BookshelfBook(
            id: row.id,
            isbn13: row.isbn13,
            title: row.title,
            authors: row.authors,
            genre: row.genre,
            era: row.era,
            publishYear: row.publishYear,
            coverUrl: row.coverUrl,
            status: row.status,
            updatedAt: row.updatedAt,
          ),
        )
        .toList();
  }

  Map<String, List<BookshelfBook>> groupBooks(
    List<BookshelfBook> books,
    BookshelfCategoryMode mode,
  ) {
    final map = <String, List<BookshelfBook>>{};

    for (final book in books) {
      final key = _resolveGroupKey(book, mode);
      map.putIfAbsent(key, () => <BookshelfBook>[]).add(book);
    }

    final sortedEntries = map.entries.toList()
      ..sort((a, b) {
        final countDiff = b.value.length.compareTo(a.value.length);
        if (countDiff != 0) {
          return countDiff;
        }
        return a.key.compareTo(b.key);
      });

    final result = <String, List<BookshelfBook>>{};
    for (final entry in sortedEntries) {
      final items = entry.value.toList()
        ..sort((a, b) {
          final timeDiff = b.updatedAt.compareTo(a.updatedAt);
          if (timeDiff != 0) {
            return timeDiff;
          }
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
      result[entry.key] = items;
    }

    return result;
  }

  Future<BookRecord?> getBookById(int id) {
    return _requireRepository().getBookById(id);
  }

  Future<void> updateBook(BookUpdateInput input) {
    return _requireRepository().updateBookBasicInfo(input);
  }

  Future<void> deleteBook(int id) {
    return _requireRepository().deleteBookById(id);
  }

  BookRepository _requireRepository() {
    final repository = _bookRepository;
    if (repository == null) {
      throw StateError('BookRepository is required for this operation.');
    }
    return repository;
  }

  String _resolveGroupKey(BookshelfBook book, BookshelfCategoryMode mode) {
    switch (mode) {
      case BookshelfCategoryMode.status:
        if (book.status == 'want_to_read') {
          return '想读';
        }
        if (book.status == 'read') {
          return '已读';
        }
        return '其他状态';
      case BookshelfCategoryMode.genre:
        final genre = book.genre?.trim();
        return (genre == null || genre.isEmpty) ? '未分类' : genre;
      case BookshelfCategoryMode.era:
        final era = book.era?.trim();
        if (era != null && era.isNotEmpty) {
          return era;
        }
        return _mapEraFromYear(book.publishYear);
    }
  }

  String _mapEraFromYear(int? year) {
    if (year == null) {
      return '未知时代';
    }
    if (year < 1900) {
      return '1900年前';
    }
    if (year <= 1949) {
      return '1900-1949';
    }
    if (year <= 1999) {
      return '1950-1999';
    }
    return '2000+';
  }
}
