class BookMetadata {
  const BookMetadata({
    required this.isbn13,
    required this.title,
    required this.authors,
    this.publishYear,
    this.coverUrl,
  });

  final String isbn13;
  final String title;
  final List<String> authors;
  final int? publishYear;
  final String? coverUrl;
}
