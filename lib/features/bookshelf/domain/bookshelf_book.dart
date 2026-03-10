enum BookshelfCategoryMode { status, genre, era }

class BookshelfBook {
  const BookshelfBook({
    required this.id,
    required this.isbn13,
    required this.title,
    required this.authors,
    this.genre,
    this.era,
    this.publishYear,
    this.coverUrl,
    required this.status,
    required this.updatedAt,
  });

  final int id;
  final String isbn13;
  final String title;
  final String authors;
  final String? genre;
  final String? era;
  final int? publishYear;
  final String? coverUrl;
  final String status;
  final int updatedAt;
}

class BookshelfGroup {
  const BookshelfGroup({required this.key, required this.books});

  final String key;
  final List<BookshelfBook> books;
}
