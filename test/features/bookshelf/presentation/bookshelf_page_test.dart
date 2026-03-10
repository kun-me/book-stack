import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:book_stack/features/bookshelf/application/bookshelf_controller.dart';
import 'package:book_stack/features/bookshelf/domain/bookshelf_book.dart';
import 'package:book_stack/features/bookshelf/presentation/bookshelf_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('bookshelf_page reflects edited title after save', (tester) async {
    final controller = _FakeBookshelfController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookshelfControllerProvider.overrideWith((ref) => controller),
        ],
        child: MaterialApp(
          home: BookshelfPage(
            editPageBuilder: (bookId) => _FakeEditPage(bookId: bookId),
          ),
        ),
      ),
    );

    expect(find.text('旧书名'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(find.text('新书名'), findsOneWidget);
    expect(find.text('旧书名'), findsNothing);
  });

  testWidgets('bookshelf_page switches to genre groups with fallback bucket', (
    tester,
  ) async {
    final controller = _FakeBookshelfController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookshelfControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: BookshelfPage()),
      ),
    );

    expect(find.text('想读 (2)'), findsOneWidget);

    await tester.tap(find.text('文学类型'));
    await tester.pumpAndSettle();

    expect(find.text('科幻 (1)'), findsOneWidget);
    expect(find.text('未分类 (1)'), findsOneWidget);
  });

  testWidgets('bookshelf_page shows delete confirm and removes item', (tester) async {
    final controller = _FakeBookshelfController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookshelfControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: BookshelfPage()),
      ),
    );

    expect(find.text('旧书名'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(find.text('确认删除'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '删除'));
    await tester.pumpAndSettle();

    expect(find.text('旧书名'), findsNothing);
  });
}

class _FakeBookshelfController extends BookshelfController {
  _FakeBookshelfController() : super(null) {
    final books = [
      const BookshelfBook(
        id: 1,
        isbn13: '9780000000001',
        title: '旧书名',
        authors: '作者',
        genre: '科幻',
        status: 'want_to_read',
        updatedAt: 1,
      ),
      const BookshelfBook(
        id: 2,
        isbn13: '9780000000002',
        title: '第二本',
        authors: '作者B',
        status: 'want_to_read',
        updatedAt: 2,
      ),
    ];
    state = state.copyWith(books: books, groups: _groupByMode(books, state.mode));
  }

  static Map<String, List<BookshelfBook>> _groupByMode(
    List<BookshelfBook> books,
    BookshelfCategoryMode mode,
  ) {
    if (mode == BookshelfCategoryMode.genre) {
      final map = <String, List<BookshelfBook>>{};
      for (final book in books) {
        final key = (book.genre == null || book.genre!.isEmpty)
            ? '未分类'
            : book.genre!;
        map.putIfAbsent(key, () => <BookshelfBook>[]).add(book);
      }
      return map;
    }
    return {'想读': books};
  }

  @override
  Future<void> load() async {}

  @override
  Future<void> updateBook(BookUpdateInput input) async {
    final updated = state.books
        .map(
          (book) => book.id == input.id
              ? BookshelfBook(
                  id: book.id,
                  isbn13: book.isbn13,
                  title: input.title,
                  authors: input.authors,
                  genre: book.genre,
                  era: book.era,
                  publishYear: book.publishYear,
                  coverUrl: book.coverUrl,
                  status: book.status,
                  updatedAt: book.updatedAt + 1,
                )
              : book,
        )
        .toList();

    state = state.copyWith(
      books: updated,
      groups: _groupByMode(updated, state.mode),
    );
  }

  @override
  Future<void> deleteBook(int id) async {
    final updated = state.books.where((book) => book.id != id).toList();
    state = state.copyWith(
      books: updated,
      groups: _groupByMode(updated, state.mode),
    );
  }

  @override
  void switchMode(BookshelfCategoryMode mode) {
    state = state.copyWith(mode: mode, groups: _groupByMode(state.books, mode));
  }
}

class _FakeEditPage extends ConsumerWidget {
  const _FakeEditPage({required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fake Edit')),
      body: Center(
        child: FilledButton(
          onPressed: () async {
            await ref.read(bookshelfControllerProvider.notifier).updateBook(
                  BookUpdateInput(
                    id: bookId,
                    title: '新书名',
                    authors: '作者',
                  ),
                );
            if (context.mounted) {
              Navigator.pop(context, true);
            }
          },
          child: const Text('保存'),
        ),
      ),
    );
  }
}
