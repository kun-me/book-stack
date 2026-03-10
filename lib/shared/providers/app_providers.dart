import 'package:book_stack/data/local/app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appDatabaseProvider = Provider((ref) => AppDatabase.instance);

final bookshelfRefreshTickProvider = StateProvider<int>((ref) => 0);
