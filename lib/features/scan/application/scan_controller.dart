import 'package:book_stack/data/local/app_database.dart';
import 'package:book_stack/features/scan/application/book_import_service.dart';
import 'package:book_stack/features/scan/data/open_library_service.dart';
import 'package:book_stack/features/scan/domain/book_metadata.dart';
import 'package:book_stack/shared/providers/app_providers.dart';
import 'package:book_stack/shared/utils/isbn_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ScanStatus { idle, loading, success, error }

class ScanState {
  const ScanState({
    this.status = ScanStatus.idle,
    this.message,
    this.detectedIsbn,
    this.lastImported,
  });

  final ScanStatus status;
  final String? message;
  final String? detectedIsbn;
  final BookMetadata? lastImported;

  ScanState copyWith({
    ScanStatus? status,
    String? message,
    String? detectedIsbn,
    BookMetadata? lastImported,
    bool clearDetectedIsbn = false,
  }) {
    return ScanState(
      status: status ?? this.status,
      message: message,
      detectedIsbn: clearDetectedIsbn
          ? null
          : (detectedIsbn ?? this.detectedIsbn),
      lastImported: lastImported ?? this.lastImported,
    );
  }
}

final openLibraryServiceProvider = Provider((ref) => OpenLibraryService());

final scanControllerProvider = StateNotifierProvider<ScanController, ScanState>(
  (ref) {
    final openLibrary = ref.watch(openLibraryServiceProvider);
    final database = ref.watch(appDatabaseProvider);
    return ScanController(
      openLibrary: openLibrary,
      database: database,
      onBookImported: () {
        final notifier = ref.read(bookshelfRefreshTickProvider.notifier);
        notifier.state = notifier.state + 1;
      },
    );
  },
);

class ScanController extends StateNotifier<ScanState> {
  ScanController({
    required OpenLibraryService openLibrary,
    required AppDatabase database,
    required void Function() onBookImported,
  }) : _openLibrary = openLibrary,
       _database = database,
       _onBookImported = onBookImported,
       super(const ScanState());

  final OpenLibraryService _openLibrary;
  final AppDatabase _database;
  final void Function() _onBookImported;

  bool _isProcessing = false;
  String? _lastHandledIsbn;
  DateTime? _lastHandledAt;

  static const _duplicateCooldown = Duration(seconds: 3);

  Future<void> onBarcodeDetected(String rawCode) async {
    await _detectIsbn(rawCode, fromCamera: true);
  }

  Future<void> onManualIsbnSubmitted(String rawCode) async {
    await _detectIsbn(rawCode, fromCamera: false);
  }

  Future<void> _detectIsbn(String rawCode, {required bool fromCamera}) async {
    if (_isProcessing) {
      return;
    }

    final normalized = IsbnUtils.normalizeToIsbn13(rawCode);
    if (normalized == null) {
      state = state.copyWith(status: ScanStatus.error, message: '未识别到有效 ISBN。');
      return;
    }

    if (fromCamera) {
      final now = DateTime.now();
      if (_lastHandledIsbn == normalized && _lastHandledAt != null) {
        if (now.difference(_lastHandledAt!) < _duplicateCooldown) {
          return;
        }
      }
      _lastHandledIsbn = normalized;
      _lastHandledAt = now;
    }

    state = state.copyWith(
      status: ScanStatus.idle,
      message: '已识别 ISBN：$normalized，请确认后添加。',
      detectedIsbn: normalized,
    );
  }

  Future<void> confirmDetectedIsbnAndImport() async {
    final isbn = state.detectedIsbn;
    if (isbn == null || isbn.isEmpty) {
      state = state.copyWith(status: ScanStatus.error, message: '请先识别或输入 ISBN。');
      return;
    }

    if (_isProcessing) {
      return;
    }

    _isProcessing = true;
    state = state.copyWith(status: ScanStatus.loading, message: null);

    try {
      BookMetadata? metadata;
      try {
        metadata = await _openLibrary.fetchByIsbn13(isbn);
      } catch (_) {
        metadata = null;
      }

      final db = await _database.database;
      final importService = BookImportService(db);
      await importService.importFromScan(
        isbn13: isbn,
        metadata: metadata,
        onImported: _onBookImported,
      );

      state = state.copyWith(
        status: ScanStatus.success,
        message: metadata == null
            ? '未命中图书信息，已按 ISBN 占位入库：$isbn'
            : '已加入书架：${metadata.title}',
        clearDetectedIsbn: true,
        lastImported: metadata,
      );
    } catch (e) {
      state = state.copyWith(status: ScanStatus.error, message: '入库失败：$e');
    } finally {
      _isProcessing = false;
    }
  }

  void resetToIdle() {
    state = state.copyWith(
      status: ScanStatus.idle,
      message: null,
      clearDetectedIsbn: true,
    );
  }
}
