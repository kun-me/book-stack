import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:book_stack/features/bookshelf/application/bookshelf_service.dart';
import 'package:book_stack/features/bookshelf/domain/bookshelf_book.dart';
import 'package:book_stack/shared/providers/app_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BookshelfState {
  const BookshelfState({
    this.loading = false,
    this.mode = BookshelfCategoryMode.status,
    this.books = const <BookshelfBook>[],
    this.groups = const <String, List<BookshelfBook>>{},
    this.error,
  });

  final bool loading;
  final BookshelfCategoryMode mode;
  final List<BookshelfBook> books;
  final Map<String, List<BookshelfBook>> groups;
  final String? error;

  BookshelfState copyWith({
    bool? loading,
    BookshelfCategoryMode? mode,
    List<BookshelfBook>? books,
    Map<String, List<BookshelfBook>>? groups,
    String? error,
    bool clearError = false,
  }) {
    return BookshelfState(
      loading: loading ?? this.loading,
      mode: mode ?? this.mode,
      books: books ?? this.books,
      groups: groups ?? this.groups,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final bookshelfServiceProvider = FutureProvider<BookshelfService>((ref) async {
  final db = await ref.watch(appDatabaseProvider).database;
  return BookshelfService(BookRepository(db));
});

final bookshelfControllerProvider =
    StateNotifierProvider<BookshelfController, BookshelfState>((ref) {
      final serviceAsync = ref.watch(bookshelfServiceProvider);
      return serviceAsync.when(
        data: (service) => BookshelfController(service)..load(),
        loading: () => BookshelfController(null)..load(),
        error: (error, stackTrace) =>
            BookshelfController(null, initError: error.toString())..load(),
      );
    });

class BookshelfController extends StateNotifier<BookshelfState> {
  BookshelfController(this._service, {String? initError})
    : super(BookshelfState(error: initError));

  final BookshelfService? _service;

  Future<void> load() async {
    if (_service == null) {
      state = state.copyWith(
        loading: false,
        error: state.error ?? '书架服务初始化失败',
      );
      return;
    }

    state = state.copyWith(loading: true, clearError: true);
    try {
      final books = await _service.listBooks();
      state = state.copyWith(
        loading: false,
        books: books,
        groups: _service.groupBooks(books, state.mode),
      );
    } catch (e) {
      state = state.copyWith(loading: false, error: '加载书架失败：$e');
    }
  }

  Future<void> deleteBook(int id) async {
    if (_service == null) {
      return;
    }

    try {
      await _service.deleteBook(id);
      await load();
    } catch (e) {
      state = state.copyWith(error: '删除失败：$e');
    }
  }

  Future<void> updateBook(BookUpdateInput input) async {
    if (_service == null) {
      return;
    }

    final title = input.title.trim();
    final authors = input.authors.trim();
    if (title.isEmpty || authors.isEmpty) {
      state = state.copyWith(error: '书名和作者不能为空');
      return;
    }

    try {
      await _service.updateBook(
        BookUpdateInput(
          id: input.id,
          title: title,
          authors: authors,
          publishYear: input.publishYear,
          coverUrl: input.coverUrl?.trim().isEmpty == true
              ? null
              : input.coverUrl?.trim(),
          genre: input.genre?.trim().isEmpty == true ? null : input.genre?.trim(),
          era: input.era?.trim().isEmpty == true ? null : input.era?.trim(),
        ),
      );
      await load();
    } catch (e) {
      state = state.copyWith(error: '保存失败：$e');
    }
  }

  void switchMode(BookshelfCategoryMode mode) {
    if (_service == null) {
      return;
    }

    state = state.copyWith(
      mode: mode,
      groups: _service.groupBooks(state.books, mode),
      clearError: true,
    );
  }
}
