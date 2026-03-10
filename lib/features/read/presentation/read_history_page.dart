import 'package:book_stack/features/read/data/read_entry_repository.dart';
import 'package:book_stack/features/shelf/data/shelf_repository.dart';
import 'package:book_stack/shared/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReadHistoryPage extends ConsumerStatefulWidget {
  const ReadHistoryPage({super.key});

  @override
  ConsumerState<ReadHistoryPage> createState() => _ReadHistoryPageState();
}

class _ReadHistoryPageState extends ConsumerState<ReadHistoryPage> {
  bool _loading = true;
  List<ReadBookSummary> _books = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final db = await ref.read(appDatabaseProvider).database;
    final repository = ReadEntryRepository(db);
    final data = await repository.listReadBookSummaries();
    if (!mounted) return;
    setState(() {
      _books = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('已读记录')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _books.isEmpty
          ? const Center(child: Text('还没有已读记录。'))
          : ListView.builder(
              itemCount: _books.length,
              itemBuilder: (context, index) {
                final item = _books[index];
                final date = DateTime.fromMillisecondsSinceEpoch(
                  item.lastReadAt,
                );
                return ListTile(
                  title: Text(item.title),
                  subtitle: Text(
                    'ISBN: ${item.isbn13}\n已读 ${item.readCount} 次 · 最近 ${date.year}-${date.month}-${date.day}',
                  ),
                  trailing: TextButton(
                    onPressed: () => _markWantToRead(item.bookId),
                    child: const Text('再加入想读'),
                  ),
                  onTap: () => _openDetails(item),
                );
              },
            ),
    );
  }

  Future<void> _markWantToRead(int bookId) async {
    final db = await ref.read(appDatabaseProvider).database;
    final shelfRepository = ShelfRepository(db);
    await shelfRepository.addOrMoveToWantToRead(bookId);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('已加入想读清单。')));
  }

  Future<void> _openDetails(ReadBookSummary book) async {
    final db = await ref.read(appDatabaseProvider).database;
    final repository = ReadEntryRepository(db);
    final entries = await repository.listEntriesByBook(book.bookId);
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(book.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (entries.isEmpty)
                  const Text('暂无已读详情')
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 20),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final date = DateTime.fromMillisecondsSinceEpoch(
                          entry.createdAt,
                        );
                        final ratingText = entry.rating == null
                            ? '未评分'
                            : '${entry.rating} 分';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            '${date.year}-${date.month}-${date.day} · $ratingText',
                          ),
                          subtitle: Text(
                            entry.comment?.isNotEmpty == true
                                ? entry.comment!
                                : '无短评',
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
