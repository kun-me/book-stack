import 'package:book_stack/features/read/data/read_entry_repository.dart';
import 'package:book_stack/features/shelf/data/shelf_repository.dart';
import 'package:book_stack/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WantToReadPage extends ConsumerStatefulWidget {
  const WantToReadPage({super.key});

  @override
  ConsumerState<WantToReadPage> createState() => _WantToReadPageState();
}

class _WantToReadPageState extends ConsumerState<WantToReadPage> {
  bool _loading = true;
  List<WantToReadItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() => _loading = true);
    final db = await ref.read(appDatabaseProvider).database;
    final repository = ShelfRepository(db);
    final rows = await repository.listWantToRead();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('想读书架')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? const Center(child: Text('还没有想读图书，先去扫码添加一本吧。'))
          : ReorderableListView.builder(
              itemCount: _items.length,
              onReorder: _onReorder,
              itemBuilder: (context, index) {
                final item = _items[index];
                return ListTile(
                  key: ValueKey(item.bookId),
                  leading: _CoverImage(url: item.coverUrl),
                  title: Text(item.title),
                  subtitle: Text(
                    '${item.authors.isEmpty ? '未知作者' : item.authors}\nISBN: ${item.isbn13}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'mark_read') {
                        _markRead(item.bookId);
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: 'mark_read',
                        child: Text('标记为已读并写短评'),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Future<void> _onReorder(int oldIndex, int newIndex) async {
    setState(() {
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });

    final db = await ref.read(appDatabaseProvider).database;
    final repository = ShelfRepository(db);
    await repository.reorderWantToRead(_items.map((e) => e.bookId).toList());
  }

  Future<void> _markRead(int bookId) async {
    final result = await showDialog<_ReadInputResult>(
      context: context,
      builder: (context) => const _ReadEntryDialog(),
    );
    if (result == null) {
      return;
    }

    final db = await ref.read(appDatabaseProvider).database;
    final readRepository = ReadEntryRepository(db);
    final shelfRepository = ShelfRepository(db);

    await readRepository.addReadEntry(
      bookId: bookId,
      rating: result.rating,
      comment: result.comment,
    );
    await shelfRepository.markAsRead(bookId);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已记录本次已读并移出想读。')));
    await _loadItems();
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

class _ReadInputResult {
  const _ReadInputResult({this.rating, this.comment});

  final int? rating;
  final String? comment;
}

class _ReadEntryDialog extends StatefulWidget {
  const _ReadEntryDialog();

  @override
  State<_ReadEntryDialog> createState() => _ReadEntryDialogState();
}

class _ReadEntryDialogState extends State<_ReadEntryDialog> {
  final _controller = TextEditingController();
  int? _rating;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('记录本次已读'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int?>(
            initialValue: _rating,
            items: const [
              DropdownMenuItem(value: null, child: Text('不评分')),
              DropdownMenuItem(value: 1, child: Text('1 分')),
              DropdownMenuItem(value: 2, child: Text('2 分')),
              DropdownMenuItem(value: 3, child: Text('3 分')),
              DropdownMenuItem(value: 4, child: Text('4 分')),
              DropdownMenuItem(value: 5, child: Text('5 分')),
            ],
            onChanged: (value) => setState(() => _rating = value),
            decoration: const InputDecoration(labelText: '评分'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: '短评（可选）',
              hintText: '写下这次阅读感受',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              _ReadInputResult(
                rating: _rating,
                comment: _controller.text.trim().isEmpty
                    ? null
                    : _controller.text.trim(),
              ),
            );
          },
          child: const Text('保存'),
        ),
      ],
    );
  }
}
