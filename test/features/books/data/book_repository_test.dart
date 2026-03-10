import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('book_repository delete cascades read_entries and shelf_items', () async {
    final db = await databaseFactory.openDatabase(inMemoryDatabasePath);
    await db.execute('PRAGMA foreign_keys = ON');

    await db.execute('''
      CREATE TABLE books (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        isbn13 TEXT NOT NULL UNIQUE,
        title TEXT NOT NULL,
        authors TEXT,
        publish_year INTEGER,
        genre TEXT,
        era TEXT,
        cover_url TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE shelf_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL UNIQUE,
        status TEXT NOT NULL,
        sort_order INTEGER,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE read_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER NOT NULL,
        rating INTEGER,
        comment TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
      )
    ''');

    final now = DateTime.now().millisecondsSinceEpoch;
    final bookId = await db.insert('books', {
      'isbn13': '9787505715660',
      'title': '测试图书',
      'authors': '作者',
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('shelf_items', {
      'book_id': bookId,
      'status': 'want_to_read',
      'created_at': now,
      'updated_at': now,
    });

    await db.insert('read_entries', {
      'book_id': bookId,
      'rating': 5,
      'comment': 'good',
      'created_at': now,
    });

    final repository = BookRepository(db);
    await repository.deleteBookById(bookId);

    final books = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM books WHERE id = ?', [bookId]),
    );
    final shelfItems = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM shelf_items WHERE book_id = ?', [bookId]),
    );
    final readEntries = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM read_entries WHERE book_id = ?', [bookId]),
    );

    expect(books, 0);
    expect(shelfItems, 0);
    expect(readEntries, 0);

    await db.close();
  });
}
