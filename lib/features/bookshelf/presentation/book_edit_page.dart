import 'package:book_stack/features/books/data/book_repository.dart';
import 'package:book_stack/features/bookshelf/application/bookshelf_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BookEditPage extends ConsumerStatefulWidget {
  const BookEditPage({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<BookEditPage> createState() => _BookEditPageState();
}

class _BookEditPageState extends ConsumerState<BookEditPage> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _authorsController = TextEditingController();
  final _yearController = TextEditingController();
  final _coverUrlController = TextEditingController();
  final _genreController = TextEditingController();
  final _eraController = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadBook();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorsController.dispose();
    _yearController.dispose();
    _coverUrlController.dispose();
    _genreController.dispose();
    _eraController.dispose();
    super.dispose();
  }

  Future<void> _loadBook() async {
    final service = await ref.read(bookshelfServiceProvider.future);
    final book = await service.getBookById(widget.bookId);

    if (!mounted) {
      return;
    }

    if (book == null) {
      setState(() => _loading = false);
      return;
    }

    _titleController.text = book.title;
    _authorsController.text = book.authors;
    _yearController.text = book.publishYear?.toString() ?? '';
    _coverUrlController.text = book.coverUrl ?? '';
    _genreController.text = book.genre ?? '';
    _eraController.text = book.era ?? '';

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('编辑图书信息')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: '书名'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '书名不能为空';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _authorsController,
                      decoration: const InputDecoration(labelText: '作者'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return '作者不能为空';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _yearController,
                      decoration: const InputDecoration(labelText: '出版年份'),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return null;
                        }
                        final parsed = int.tryParse(text);
                        if (parsed == null || parsed < 0 || parsed > 3000) {
                          return '请输入有效年份';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _coverUrlController,
                      decoration: const InputDecoration(labelText: '封面 URL（可选）'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _genreController,
                      decoration: const InputDecoration(labelText: '文学类型（可选）'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _eraController,
                      decoration: const InputDecoration(labelText: '时代（可选）'),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? '保存中...' : '保存'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);
    try {
      final yearText = _yearController.text.trim();
      final publishYear = yearText.isEmpty ? null : int.parse(yearText);

      await ref
          .read(bookshelfControllerProvider.notifier)
          .updateBook(
            BookUpdateInput(
              id: widget.bookId,
              title: _titleController.text,
              authors: _authorsController.text,
              publishYear: publishYear,
              coverUrl: _coverUrlController.text,
              genre: _genreController.text,
              era: _eraController.text,
            ),
          );

      if (!mounted) {
        return;
      }
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败：$e')));
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
