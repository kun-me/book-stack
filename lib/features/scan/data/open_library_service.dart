import 'dart:convert';

import 'package:book_stack/features/scan/domain/book_metadata.dart';
import 'package:http/http.dart' as http;

class OpenLibraryService {
  OpenLibraryService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<BookMetadata?> fetchByIsbn13(String isbn13) async {
    final fromOpenLibrary = await _fetchFromOpenLibrary(isbn13);
    if (fromOpenLibrary != null) {
      return fromOpenLibrary;
    }
    return _fetchFromGoogleBooks(isbn13);
  }

  Future<BookMetadata?> _fetchFromOpenLibrary(String isbn13) async {
    final uri = Uri.parse(
      'https://openlibrary.org/api/books?bibkeys=ISBN:$isbn13&format=json&jscmd=data',
    );

    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Open Library request failed: ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final key = 'ISBN:$isbn13';
    final payload = decoded[key];
    if (payload is! Map<String, dynamic>) {
      return null;
    }

    final title = (payload['title'] as String?)?.trim();
    final authorsJson = payload['authors'];
    final authors = <String>[];
    if (authorsJson is List) {
      for (final item in authorsJson) {
        if (item is Map<String, dynamic>) {
          final name = (item['name'] as String?)?.trim();
          if (name != null && name.isNotEmpty) {
            authors.add(name);
          }
        }
      }
    }

    int? publishYear;
    final publishDate = payload['publish_date'];
    if (publishDate is String && publishDate.isNotEmpty) {
      final yearMatch = RegExp(r'(19|20)\d{2}').firstMatch(publishDate);
      if (yearMatch != null) {
        publishYear = int.tryParse(yearMatch.group(0)!);
      }
    }

    String? coverUrl;
    final cover = payload['cover'];
    if (cover is Map<String, dynamic>) {
      coverUrl =
          (cover['medium'] ?? cover['large'] ?? cover['small']) as String?;
    }

    return BookMetadata(
      isbn13: isbn13,
      title: (title == null || title.isEmpty) ? '未知书名' : title,
      authors: authors,
      publishYear: publishYear,
      coverUrl: coverUrl,
    );
  }

  Future<BookMetadata?> _fetchFromGoogleBooks(String isbn13) async {
    final uri = Uri.parse(
      'https://www.googleapis.com/books/v1/volumes?q=isbn:$isbn13',
    );

    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      return null;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return null;
    }

    final items = decoded['items'];
    if (items is! List || items.isEmpty) {
      return null;
    }

    final first = items.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }

    final volumeInfo = first['volumeInfo'];
    if (volumeInfo is! Map<String, dynamic>) {
      return null;
    }

    final title = (volumeInfo['title'] as String?)?.trim();

    final authors = <String>[];
    final authorsJson = volumeInfo['authors'];
    if (authorsJson is List) {
      for (final item in authorsJson) {
        if (item is String && item.trim().isNotEmpty) {
          authors.add(item.trim());
        }
      }
    }

    int? publishYear;
    final publishedDate = volumeInfo['publishedDate'];
    if (publishedDate is String && publishedDate.isNotEmpty) {
      final yearMatch = RegExp(r'(18|19|20)\d{2}').firstMatch(publishedDate);
      if (yearMatch != null) {
        publishYear = int.tryParse(yearMatch.group(0)!);
      }
    }

    String? coverUrl;
    final imageLinks = volumeInfo['imageLinks'];
    if (imageLinks is Map<String, dynamic>) {
      coverUrl =
          (imageLinks['thumbnail'] ??
              imageLinks['smallThumbnail'] ??
              imageLinks['small'] ??
              imageLinks['medium'] ??
              imageLinks['large']) as String?;
    }

    if (title == null || title.isEmpty) {
      return null;
    }

    return BookMetadata(
      isbn13: isbn13,
      title: title,
      authors: authors,
      publishYear: publishYear,
      coverUrl: coverUrl,
    );
  }
}
