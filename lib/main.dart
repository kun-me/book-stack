import 'package:book_stack/features/root/presentation/root_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(const ProviderScope(child: BookStackApp()));
}

class BookStackApp extends StatelessWidget {
  const BookStackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'bookStack',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const RootPage(),
    );
  }
}
