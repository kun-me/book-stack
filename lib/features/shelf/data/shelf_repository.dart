import 'package:sqflite/sqflite.dart';

class WantToReadItem {
  const WantToReadItem({
    required this.bookId,
    required this.title,
    required this.authors,
    required this.isbn13,
    this.coverUrl,
    required this.sortOrder,
  });

  final int bookId;
  final String title;
  final String authors;
  final String isbn13;
  final String? coverUrl;
  final int sortOrder;
}

class ShelfRepository {
  ShelfRepository(this._db);

  final DatabaseExecutor _db;

  Future<void> addOrMoveToWantToRead(int bookId) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final maxRows = await _db.rawQuery(
      "SELECT COALESCE(MAX(sort_order), -1) AS max_order FROM shelf_items WHERE status = 'want_to_read'",
    );
    final maxOrder = (maxRows.first['max_order'] as int?) ?? -1;
    final nextOrder = maxOrder + 1;

    await _db.rawInsert(
      '''
      INSERT INTO shelf_items (book_id, status, sort_order, created_at, updated_at)
      VALUES (?, 'want_to_read', ?, ?, ?)
      ON CONFLICT(book_id) DO UPDATE SET
        status = 'want_to_read',
        sort_order = excluded.sort_order,
        updated_at = excluded.updated_at
      ''',
      [bookId, nextOrder, now, now],
    );
  }

  Future<List<WantToReadItem>> listWantToRead() async {
    final rows = await _db.rawQuery('''
      SELECT b.id, b.title, b.authors, b.cover_url, b.isbn13, s.sort_order, s.updated_at
      FROM shelf_items s
      JOIN books b ON b.id = s.book_id
      WHERE s.status = 'want_to_read'
      ORDER BY s.sort_order ASC, s.updated_at DESC
      ''');

    return rows
        .map(
          (row) => WantToReadItem(
            bookId: row['id'] as int,
            title: row['title'] as String,
            authors: (row['authors'] as String?) ?? '',
            isbn13: row['isbn13'] as String,
            coverUrl: row['cover_url'] as String?,
            sortOrder: (row['sort_order'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<void> markAsRead(int bookId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.update(
      'shelf_items',
      {'status': 'read', 'sort_order': null, 'updated_at': now},
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
  }

  Future<void> reorderWantToRead(List<int> orderedBookIds) async {
    for (var i = 0; i < orderedBookIds.length; i++) {
      await _db.update(
        'shelf_items',
        {'sort_order': i},
        where: 'book_id = ? AND status = ?',
        whereArgs: [orderedBookIds[i], 'want_to_read'],
      );
    }
  }
}
