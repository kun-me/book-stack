import 'package:sqflite/sqflite.dart';

class ReadEntry {
  const ReadEntry({
    required this.id,
    required this.bookId,
    this.rating,
    this.comment,
    required this.createdAt,
  });

  final int id;
  final int bookId;
  final int? rating;
  final String? comment;
  final int createdAt;
}

class ReadBookSummary {
  const ReadBookSummary({
    required this.bookId,
    required this.isbn13,
    required this.title,
    required this.authors,
    this.coverUrl,
    required this.readCount,
    required this.lastReadAt,
  });

  final int bookId;
  final String isbn13;
  final String title;
  final String authors;
  final String? coverUrl;
  final int readCount;
  final int lastReadAt;
}

class ReadEntryRepository {
  ReadEntryRepository(this._db);

  final DatabaseExecutor _db;

  Future<void> addReadEntry({
    required int bookId,
    int? rating,
    String? comment,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.insert('read_entries', {
      'book_id': bookId,
      'rating': rating,
      'comment': comment,
      'created_at': now,
    });
  }

  Future<List<ReadEntry>> listEntriesByBook(int bookId) async {
    final rows = await _db.query(
      'read_entries',
      where: 'book_id = ?',
      whereArgs: [bookId],
      orderBy: 'created_at DESC',
    );

    return rows
        .map(
          (row) => ReadEntry(
            id: row['id'] as int,
            bookId: row['book_id'] as int,
            rating: row['rating'] as int?,
            comment: row['comment'] as String?,
            createdAt: row['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<List<ReadBookSummary>> listReadBookSummaries() async {
    final rows = await _db.rawQuery('''
      SELECT
        b.id AS book_id,
        b.isbn13,
        b.title,
        b.authors,
        b.cover_url,
        COUNT(r.id) AS read_count,
        MAX(r.created_at) AS last_read_at
      FROM read_entries r
      JOIN books b ON b.id = r.book_id
      GROUP BY b.id
      ORDER BY last_read_at DESC
    ''');

    return rows
        .map(
          (row) => ReadBookSummary(
            bookId: row['book_id'] as int,
            isbn13: row['isbn13'] as String,
            title: row['title'] as String,
            authors: (row['authors'] as String?) ?? '',
            coverUrl: row['cover_url'] as String?,
            readCount: row['read_count'] as int,
            lastReadAt: row['last_read_at'] as int,
          ),
        )
        .toList();
  }
}
