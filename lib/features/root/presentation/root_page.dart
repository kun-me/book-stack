import 'package:book_stack/features/bookshelf/presentation/bookshelf_page.dart';
import 'package:book_stack/features/read/presentation/read_history_page.dart';
import 'package:book_stack/features/scan/presentation/scan_page.dart';
import 'package:book_stack/features/shelf/presentation/want_to_read_page.dart';
import 'package:flutter/material.dart';

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  final _pages = const [
    ScanPage(),
    BookshelfPage(),
    WantToReadPage(),
    ReadHistoryPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          setState(() => _index = index);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.camera_alt), label: '扫描'),
          NavigationDestination(icon: Icon(Icons.menu_book), label: '书架'),
          NavigationDestination(icon: Icon(Icons.bookmark), label: '想读'),
          NavigationDestination(icon: Icon(Icons.history), label: '已读'),
        ],
      ),
    );
  }
}
