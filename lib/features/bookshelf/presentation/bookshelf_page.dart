import 'package:book_stack/features/bookshelf/application/bookshelf_controller.dart';
import 'package:book_stack/features/bookshelf/domain/bookshelf_book.dart';
import 'package:book_stack/features/bookshelf/presentation/book_edit_page.dart';
import 'package:book_stack/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BookshelfPage extends ConsumerStatefulWidget {
  const BookshelfPage({super.key, this.editPageBuilder});

  final Widget Function(int bookId)? editPageBuilder;

  @override
  ConsumerState<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState extends ConsumerState<BookshelfPage> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookshelfControllerProvider);

    ref.listen(bookshelfControllerProvider, (previous, next) {
      final error = next.error;
      if (error != null && error != previous?.error) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    });

    ref.listen(bookshelfRefreshTickProvider, (previous, next) {
      if (previous != null && previous != next) {
        ref.read(bookshelfControllerProvider.notifier).load();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('书架'),
        actions: [
          IconButton(
            onPressed: () {
              ref.read(bookshelfControllerProvider.notifier).load();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<BookshelfCategoryMode>(
              selected: {state.mode},
              segments: const [
                ButtonSegment(
                  value: BookshelfCategoryMode.status,
                  label: Text('状态'),
                ),
                ButtonSegment(
                  value: BookshelfCategoryMode.genre,
                  label: Text('文学类型'),
                ),
                ButtonSegment(
                  value: BookshelfCategoryMode.era,
                  label: Text('时代'),
                ),
              ],
              onSelectionChanged: (value) {
                final mode = value.first;
                ref.read(bookshelfControllerProvider.notifier).switchMode(mode);
              },
            ),
          ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildBody(BookshelfState state) {
    if (state.loading && state.groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.groups.isEmpty) {
      return const Center(child: Text('书架暂无图书，先去扫码添加吧。'));
    }

    final groups = state.groups.entries.toList();
    return ListView.builder(
      itemCount: groups.length,
      itemBuilder: (context, groupIndex) {
        final group = groups[groupIndex];
        final books = group.value;

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${group.key} (${books.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...books.map((book) => _bookTile(context, book)),
            ],
          ),
        );
      },
    );
  }

  Widget _bookTile(BuildContext context, BookshelfBook book) {
    return Card(
      child: ListTile(
        leading: _CoverImage(url: book.coverUrl),
        title: Text(book.title),
        subtitle: Text(
          '${book.authors.isEmpty ? '未知作者' : book.authors}\nISBN: ${book.isbn13}',
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'edit') {
              await _openEdit(book.id);
              return;
            }
            if (value == 'delete') {
              await _confirmDelete(book.id, book.title);
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('编辑')),
            PopupMenuItem(value: 'delete', child: Text('删除')),
          ],
        ),
      ),
    );
  }

  Future<void> _openEdit(int bookId) async {
    final editPageBuilder = widget.editPageBuilder;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            editPageBuilder?.call(bookId) ?? BookEditPage(bookId: bookId),
      ),
    );

    if (changed == true) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存成功')));
      await ref.read(bookshelfControllerProvider.notifier).load();
    }
  }

  Future<void> _confirmDelete(int bookId, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('确认删除'),
          content: Text('确定删除《$title》吗？该书关联记录会一并删除。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await ref.read(bookshelfControllerProvider.notifier).deleteBook(bookId);
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const SizedBox(
        width: 48,
        height: 64,
        child: ColoredBox(
          color: Color(0xFFE5E7EB),
          child: Icon(Icons.menu_book),
        ),
      );
    }

    return Image.network(
      url!,
      width: 48,
      height: 64,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => const SizedBox(
        width: 48,
        height: 64,
        child: ColoredBox(
          color: Color(0xFFE5E7EB),
          child: Icon(Icons.menu_book),
        ),
      ),
    );
  }
}
