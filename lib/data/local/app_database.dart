import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    final documentsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(documentsDir.path, 'book_stack.db');

    _database = await openDatabase(
      dbPath,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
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

        await db.execute('CREATE INDEX idx_books_isbn13 ON books(isbn13)');

        await db.execute(
          'CREATE INDEX idx_shelf_status_updated ON shelf_items(status, updated_at DESC)',
        );
        await db.execute(
          'CREATE INDEX idx_shelf_status_sort ON shelf_items(status, sort_order ASC)',
        );
        await db.execute(
          'CREATE INDEX idx_read_entries_book_created ON read_entries(book_id, created_at DESC)',
        );

        await _backfillWantToReadOrder(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE shelf_items ADD COLUMN sort_order INTEGER',
          );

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

          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_shelf_status_sort ON shelf_items(status, sort_order ASC)',
          );
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_read_entries_book_created ON read_entries(book_id, created_at DESC)',
          );

          await _backfillWantToReadOrder(db);
        }

        if (oldVersion < 3) {
          await db.execute('ALTER TABLE books ADD COLUMN genre TEXT');
          await db.execute('ALTER TABLE books ADD COLUMN era TEXT');
        }
      },
    );

    return _database!;
  }

  static Future<void> _backfillWantToReadOrder(DatabaseExecutor db) async {
    final rows = await db.query(
      'shelf_items',
      columns: ['id'],
      where: "status = 'want_to_read'",
      orderBy: 'updated_at DESC',
    );

    var index = 0;
    for (final row in rows) {
      await db.update(
        'shelf_items',
        {'sort_order': index},
        where: 'id = ?',
        whereArgs: [row['id']],
      );
      index += 1;
    }
  }
}
