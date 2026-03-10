import 'package:sqflite/sqflite.dart';

class BookRecord {
  const BookRecord({
    required this.id,
    required this.isbn13,
    required this.title,
    required this.authors,
    this.publishYear,
    this.genre,
    this.era,
    this.coverUrl,
    this.updatedAt,
  });

  final int id;
  final String isbn13;
  final String title;
  final String authors;
  final int? publishYear;
  final String? genre;
  final String? era;
  final String? coverUrl;
  final int? updatedAt;
}

class BookshelfBookRecord {
  const BookshelfBookRecord({
    required this.id,
    required this.isbn13,
    required this.title,
    required this.authors,
    required this.status,
    this.publishYear,
    this.genre,
    this.era,
    this.coverUrl,
    required this.updatedAt,
  });

  final int id;
  final String isbn13;
  final String title;
  final String authors;
  final String status;
  final int? publishYear;
  final String? genre;
  final String? era;
  final String? coverUrl;
  final int updatedAt;
}

class BookUpdateInput {
  const BookUpdateInput({
    required this.id,
    required this.title,
    required this.authors,
    this.publishYear,
    this.coverUrl,
    this.genre,
    this.era,
  });

  final int id;
  final String title;
  final String authors;
  final int? publishYear;
  final String? coverUrl;
  final String? genre;
  final String? era;
}

class BookRepository {
  BookRepository(this._db);

  final DatabaseExecutor _db;

  Future<int> upsertBook({
    required String isbn13,
    required String title,
    required String authors,
    int? publishYear,
    String? coverUrl,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.rawInsert(
      '''
      INSERT INTO books (isbn13, title, authors, publish_year, cover_url, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(isbn13) DO UPDATE SET
        title = excluded.title,
        authors = excluded.authors,
        publish_year = excluded.publish_year,
        cover_url = excluded.cover_url,
        updated_at = excluded.updated_at
      ''',
      [isbn13, title, authors, publishYear, coverUrl, now, now],
    );

    final rows = await _db.query(
      'books',
      columns: [
        'id',
        'isbn13',
        'title',
        'authors',
        'publish_year',
        'genre',
        'era',
        'cover_url',
        'updated_at',
      ],
      where: 'isbn13 = ?',
      whereArgs: [isbn13],
      limit: 1,
    );

    if (rows.isEmpty) {
      throw StateError('Book upsert succeeded but record not found.');
    }

    return rows.first['id'] as int;
  }

  Future<List<BookshelfBookRecord>> listBookshelfBooks() async {
    final rows = await _db.rawQuery('''
      SELECT
        b.id,
        b.isbn13,
        b.title,
        b.authors,
        b.publish_year,
        b.genre,
        b.era,
        b.cover_url,
        b.updated_at,
        s.status,
        s.updated_at AS shelf_updated_at
      FROM shelf_items s
      JOIN books b ON b.id = s.book_id
      ORDER BY
        s.updated_at DESC,
        b.updated_at DESC,
        LOWER(b.title) ASC
    ''');

    return rows
        .map(
          (row) => BookshelfBookRecord(
            id: row['id'] as int,
            isbn13: row['isbn13'] as String,
            title: row['title'] as String,
            authors: (row['authors'] as String?) ?? '',
            status: row['status'] as String,
            publishYear: row['publish_year'] as int?,
            genre: row['genre'] as String?,
            era: row['era'] as String?,
            coverUrl: row['cover_url'] as String?,
            updatedAt: (row['shelf_updated_at'] as int?) ??
                (row['updated_at'] as int?) ??
                0,
          ),
        )
        .toList();
  }

  Future<BookRecord?> getBookById(int id) async {
    final rows = await _db.query(
      'books',
      columns: [
        'id',
        'isbn13',
        'title',
        'authors',
        'publish_year',
        'genre',
        'era',
        'cover_url',
        'updated_at',
      ],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    final row = rows.first;
    return BookRecord(
      id: row['id'] as int,
      isbn13: row['isbn13'] as String,
      title: row['title'] as String,
      authors: (row['authors'] as String?) ?? '',
      publishYear: row['publish_year'] as int?,
      genre: row['genre'] as String?,
      era: row['era'] as String?,
      coverUrl: row['cover_url'] as String?,
      updatedAt: row['updated_at'] as int?,
    );
  }

  Future<void> updateBookBasicInfo(BookUpdateInput input) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.update(
      'books',
      {
        'title': input.title,
        'authors': input.authors,
        'publish_year': input.publishYear,
        'genre': input.genre,
        'era': input.era,
        'cover_url': input.coverUrl,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [input.id],
    );
  }

  Future<void> deleteBookById(int id) async {
    await _db.delete('books', where: 'id = ?', whereArgs: [id]);
  }
}
