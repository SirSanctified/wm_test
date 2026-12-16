import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import '../common/offline_exception.dart';
import 'transaction.dart';
import 'transaction_dto.dart';
import 'transaction_mapping.dart';

/// The activity list, newest first. Screens get domain models; DTOs and
/// JSON stay behind this interface.
abstract interface class TransactionRepository {
  /// Every filter is optional and they combine:
  /// - [type], [status] and [recipientId] narrow the list
  /// - [search] matches recipient names, nicknames and references
  /// - [before] and [after] are exclusive bounds on `createdAt`; pass the
  ///   last item's `createdAt` as [before] to get the next page
  /// - [limit] caps the result
  Future<List<Transaction>> getTransactions({
    int? limit,
    TransactionType? type,
    TransactionStatus? status,
    String? recipientId,
    String? search,
    DateTime? before,
    DateTime? after,
  });

  /// Throws [TransactionNotFound] for an id that doesn't exist.
  Future<Transaction> getTransaction(String id);

  /// Fires after the list changes, such as when a transfer is sent. Screens
  /// that show transactions reload when it fires.
  Stream<void> get changes;
}

final class TransactionNotFound implements Exception {
  const TransactionNotFound(this.id);

  final String id;

  @override
  String toString() => 'TransactionNotFound: $id';
}

/// Reads the seeded transactions.json.
///
/// It can't open the file itself: `lib/core/models` is plain Dart, with no
/// Flutter imports, and on a phone the assets live inside the app bundle,
/// not in a folder. So whoever creates it passes [loadJson]: the app uses
/// rootBundle, tests read the file from disk.
class MockTransactionRepository implements TransactionRepository {
  MockTransactionRepository(
    this._loadJson, {
    this.latency = const Duration(milliseconds: 800),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Future<String> Function() _loadJson;
  final DateTime Function() _now;

  /// How long each call waits, so loading states are visible. Tests pass
  /// Duration.zero.
  final Duration latency;

  /// The debug menu switches this on to rehearse the error states. Every
  /// call then throws [OfflineException] until it's switched off.
  bool simulateOffline = false;

  Future<List<Transaction>>? _cache;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Puts a new transaction at the top, as the server would after a
  /// transfer. Only the mock needs this: a real list comes from the server.
  Future<void> record(Transaction transaction) async {
    final all = await _all();
    _cache = Future.value(
      List<Transaction>.unmodifiable([transaction, ...all]),
    );
    _changes.add(null);
  }

  @override
  Future<List<Transaction>> getTransactions({
    int? limit,
    TransactionType? type,
    TransactionStatus? status,
    String? recipientId,
    String? search,
    DateTime? before,
    DateTime? after,
  }) async {
    assert(limit == null || limit > 0, 'limit must be positive');
    await _network();
    final query = search?.trim().toLowerCase() ?? '';

    final matches = (await _all()).where(
      (t) =>
          (type == null || t.type == type) &&
          (status == null || t.status == status) &&
          (recipientId == null ||
              t is Transfer && t.recipient.id == recipientId) &&
          (before == null || t.createdAt.isBefore(before)) &&
          (after == null || t.createdAt.isAfter(after)) &&
          (query.isEmpty || _matches(t, query)),
    );
    // take() never throws when there are fewer items than the limit.
    return List<Transaction>.unmodifiable(
      limit == null ? matches : matches.take(limit),
    );
  }

  @override
  Future<Transaction> getTransaction(String id) async {
    await _network();
    for (final transaction in await _all()) {
      if (transaction.id == id) return transaction;
    }
    throw TransactionNotFound(id);
  }

  Future<void> _network() async {
    await Future<void>.delayed(latency);
    if (simulateOffline) throw const OfflineException();
  }

  /// Parsed once, then shared by every call. A failed load isn't cached, so
  /// the next call tries again.
  Future<List<Transaction>> _all() async {
    final cached = _cache;
    if (cached != null) return cached;
    final loading = _load();
    _cache = loading;
    try {
      return await loading;
    } on Object {
      _cache = null;
      rethrow;
    }
  }

  Future<List<Transaction>> _load() async {
    final source = await _loadJson();
    final response = await _parseInBackground(source);
    final shift = _now().toUtc().difference(
      DateTime.parse(response.generatedAt),
    );
    return List<Transaction>.unmodifiable([
      for (final dto in response.transactions) dto.toDomain(shift: shift),
    ]);
  }

  /// About 500 KB of JSON takes long enough to drop frames, so it's decoded
  /// on another isolate: the string goes over and the DTOs come back.
  /// Static, so the closure can't capture `this` and copy the repository.
  static Future<TransactionsResponseDto> _parseInBackground(String source) =>
      Isolate.run(
        () => TransactionsResponseDto.fromJson(
          jsonDecode(source) as Map<String, Object?>,
        ),
      );

  static bool _matches(Transaction transaction, String query) {
    if (transaction.reference.toLowerCase().contains(query)) return true;
    return switch (transaction) {
      Transfer(:final recipient) =>
        recipient.name.toLowerCase().contains(query) ||
            (recipient.nickname?.toLowerCase().contains(query) ?? false),
      TopUp() => 'added money'.contains(query),
    };
  }
}
