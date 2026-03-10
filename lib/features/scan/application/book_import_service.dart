import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:book_stack/features/scan/domain/book_metadata.dart';
import 'package:book_stack/features/shelf/data/shelf_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

class BookImportService {
  BookImportService(this._db);

  final Database _db;

  Future<void> importFromScan({
    required String isbn13,
    BookMetadata? metadata,
    VoidCallback? onImported,
  }) async {
    await _db.transaction((txn) async {
      final bookRepository = BookRepository(txn);
      final shelfRepository = ShelfRepository(txn);

      final title = metadata?.title ?? '未知书名';
      final authors = (metadata?.authors ?? const <String>[]).join(', ');

      final bookId = await bookRepository.upsertBook(
        isbn13: isbn13,
        title: title,
        authors: authors,
        publishYear: metadata?.publishYear,
        coverUrl: metadata?.coverUrl,
      );

      await shelfRepository.addOrMoveToWantToRead(bookId);
    });

    onImported?.call();
  }
}
