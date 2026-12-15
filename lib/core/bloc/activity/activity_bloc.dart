import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/activity/transaction.dart';
import '../../models/activity/transaction_repository.dart';
import '../../models/format/formats.dart';
import '../../../features/activity/activity.dart';

import '../transformers.dart';

part 'activity_event.dart';
part 'activity_state.dart';

/// The Activity list: chips, search, pages of rows grouped by day, and the
/// month summary.
///
/// A Bloc, not a Cubit, because events need different rules when they
/// overlap: a new query cancels the old one (restartable), and a next-page
/// request is ignored while one is loading (droppable). Each rule is one
/// transformer on one handler.
class ActivityBloc extends Bloc<ActivityEvent, ActivityState> {
  ActivityBloc({
    required this._transactions,
    DateTime Function()? now,
    this.pageSize = 40,
    this.searchDelay = const Duration(milliseconds: 300),
  }) : _now = now ?? DateTime.now,
       super(const ActivityState()) {
    on<ActivityQueryEvent>(_onQuery, transformer: restartable());
    on<ActivityNextPageRequested>(_onNextPage, transformer: droppable());
    // A new transfer: reload quietly, keeping the rows on screen.
    _changes = _transactions.changes.listen((_) => add(ActivityRefreshed()));
  }

  late final StreamSubscription<void> _changes;
  final TransactionRepository _transactions;
  final DateTime Function() _now;

  /// Rows per request. 40 fills two tall screens.
  final int pageSize;

  /// How long typing must pause before a search runs. Tests pass zero.
  final Duration searchDelay;

  /// Goes up each time a new query starts. A next page that was loading for
  /// an older query sees the number has moved and throws its rows away.
  int _queryId = 0;

  /// The search box's text, kept the moment it's typed. A chip tapped during
  /// the debounce pause cancels the waiting search, so the chip's query must
  /// include this text or the search would be lost.
  String _typed = '';

  Future<void> _onQuery(
    ActivityQueryEvent event,
    Emitter<ActivityState> emit,
  ) async {
    try {
      if (event is ActivitySearchChanged) _typed = event.text.trim();
      final filter = switch (event) {
        ActivityFilterChanged(filter: final chosen) => chosen,
        _ => state.filter,
      };
      final search = _typed;

      final loaded = state.status == ActivityStatus.loaded;
      // Tapping the chip that's already on, or adding a trailing space,
      // changes nothing on screen.
      if (event is! ActivityRefreshed &&
          event is! ActivityRetried &&
          loaded &&
          filter == state.filter &&
          search == state.search) {
        return;
      }

      if (event is ActivitySearchChanged) {
        // Debounce. Another keystroke restarts this handler; when this
        // await finishes, emit.isDone tells the old one to stop.
        await Future<void>.delayed(searchDelay);
        if (emit.isDone) return;
      }

      final queryId = ++_queryId;
      final keepContent = event is ActivityRefreshed && loaded;
      if (!keepContent) {
        emit(
          state.copyWith(
            status: ActivityStatus.loading,
            filter: filter,
            search: search,
            loadingMore: false,
            loadMoreFailed: false,
          ),
        );
      }

      final now = _now();
      final wantsSummary =
          search.isEmpty &&
          (filter == ActivityFilter.all || filter == ActivityFilter.sent);
      final Future<List<Transaction>?> thisMonth = wantsSummary
          ? _transactions.getTransactions(
              type: TransactionType.transfer,
              after: DateTime(now.year, now.month),
            )
          : Future.value();

      try {
        final (page, month) = await (_page(filter, search), thisMonth).wait;
        if (emit.isDone || queryId != _queryId) return;
        emit(
          ActivityState(
            status: ActivityStatus.loaded,
            filter: filter,
            search: search,
            entries: List.unmodifiable(_entries(page, now: now)),
            summary: month == null ? null : _summary(month, now: now),
            cursor: page.isEmpty ? null : page.last.createdAt,
            hasMore: page.length == pageSize,
            refreshFailures: state.refreshFailures,
          ),
        );
      } on ParallelWaitError catch (error, stackTrace) {
        addError(error, stackTrace);
        if (emit.isDone || queryId != _queryId) return;
        emit(
          keepContent
              ? state.copyWith(refreshFailures: state.refreshFailures + 1)
              : state.copyWith(status: ActivityStatus.failed),
        );
      }
    } finally {
      // Always, even when a newer event replaced this one, so the pull-to-
      // refresh spinner never hangs.
      if (event is ActivityRefreshed) event._finish();
    }
  }

  Future<void> _onNextPage(
    ActivityNextPageRequested event,
    Emitter<ActivityState> emit,
  ) async {
    final cursor = state.cursor;
    if (state.status != ActivityStatus.loaded ||
        !state.hasMore ||
        state.loadingMore ||
        cursor == null) {
      return;
    }

    final queryId = _queryId;
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));
    try {
      final page = await _page(state.filter, state.search, before: cursor);
      // The chips or the search changed while this page loaded.
      if (queryId != _queryId) return;
      emit(
        state.copyWith(
          entries: List.unmodifiable([
            ...state.entries,
            ..._entries(page, now: _now(), after: state.entries),
          ]),
          cursor: () => page.isEmpty ? cursor : page.last.createdAt,
          hasMore: page.length == pageSize,
          loadingMore: false,
        ),
      );
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      if (queryId != _queryId) return;
      emit(state.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }

  Future<List<Transaction>> _page(
    ActivityFilter filter,
    String search, {
    DateTime? before,
  }) {
    return _transactions.getTransactions(
      limit: pageSize,
      type: filter.type,
      status: filter.status,
      search: search.isEmpty ? null : search,
      before: before,
    );
  }

  /// Rows with a header in front of each new day. [after] is what's already
  /// on screen: when a page continues the same day, no second header.
  static List<ActivityEntry> _entries(
    List<Transaction> page, {
    required DateTime now,
    List<ActivityEntry> after = const [],
  }) {
    var lastDay = after.reversed.whereType<ActivityHeader>().firstOrNull?.label;
    final entries = <ActivityEntry>[];
    for (final transaction in page) {
      final day = Formats.day(
        transaction.createdAt.toLocal(),
        now: now,
        long: true,
      );
      if (day != lastDay) {
        entries.add(ActivityHeader(day));
        lastDay = day;
      }
      entries.add(
        ActivityItem(
          TransactionRow.from(transaction, now: now, showDay: false),
        ),
      );
    }
    return entries;
  }

  static MonthSummary _summary(
    List<Transaction> month, {
    required DateTime now,
  }) {
    final transfers = month.whereType<Transfer>().toList();
    final sent = transfers
        .where((t) => t.status != TransactionStatus.failed)
        .toList();
    final cents = sent.fold(0, (sum, t) => sum + t.totalCents);
    return MonthSummary(
      title: 'Sent in ${Formats.month(now.month)}',
      amount: Formats.usd(cents),
      spokenAmount: Formats.spokenUSD(cents),
      sentCount: sent.length,
      failedCount: transfers.length - sent.length,
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
