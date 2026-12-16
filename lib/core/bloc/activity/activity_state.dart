part of 'activity_bloc.dart';

/// The chips above the list.
enum ActivityFilter {
  all('All'),
  sent('Sent'),
  added('Added'),
  failed('Failed');

  const ActivityFilter(this.label);

  final String label;

  /// What the chip asks the repository for.
  TransactionType? get type => switch (this) {
    ActivityFilter.sent => TransactionType.transfer,
    ActivityFilter.added => TransactionType.topUp,
    ActivityFilter.all || ActivityFilter.failed => null,
  };

  TransactionStatus? get status =>
      this == ActivityFilter.failed ? TransactionStatus.failed : null;
}

enum ActivityStatus {
  /// The first page is loading: skeleton rows under the controls.
  loading,

  /// Rows on screen (or an empty state, when there are none).
  loaded,

  /// The first page failed: the error card.
  failed,
}

/// One item in the list: a day header or a transaction. The list is one
/// flat sequence of both, so ListView.builder can build any index directly.
sealed class ActivityEntry {
  const ActivityEntry();
}

final class ActivityHeader extends ActivityEntry {
  const ActivityHeader(this.label);

  /// "Today", "Yesterday", "5 December".
  final String label;

  @override
  bool operator ==(Object other) =>
      other is ActivityHeader && other.label == label;

  @override
  int get hashCode => label.hashCode;
}

final class ActivityItem extends ActivityEntry {
  const ActivityItem(this.row);

  final TransactionRow row;

  @override
  bool operator ==(Object other) => other is ActivityItem && other.row == row;

  @override
  int get hashCode => row.hashCode;
}

/// The sand card at the top: "Sent in December $373.98, 2 transfers,
/// 1 failed, refunded". Failed transfers were refunded, so they're counted
/// but not added to the total.
@immutable
final class MonthSummary {
  const MonthSummary({
    required this.title,
    required this.amount,
    required this.spokenAmount,
    required this.sentCount,
    required this.failedCount,
  });

  /// "Sent in December".
  final String title;

  /// "$373.98".
  final String amount;

  /// "373 pounds 98", for screen readers.
  final String spokenAmount;
  final int sentCount;
  final int failedCount;

  /// "2 transfers".
  String get countLabel =>
      '$sentCount ${sentCount == 1 ? 'transfer' : 'transfers'}';

  /// "1 failed, refunded", or null when nothing failed.
  String? get failedLabel =>
      failedCount == 0 ? null : '$failedCount failed, refunded';

  @override
  bool operator ==(Object other) =>
      other is MonthSummary &&
      other.title == title &&
      other.amount == amount &&
      other.sentCount == sentCount &&
      other.failedCount == failedCount;

  @override
  int get hashCode => Object.hash(title, amount, sentCount, failedCount);
}

@immutable
final class ActivityState {
  const ActivityState({
    this.status = ActivityStatus.loading,
    this.filter = ActivityFilter.all,
    this.search = '',
    this.entries = const [],
    this.summary,
    this.cursor,
    this.hasMore = false,
    this.loadingMore = false,
    this.loadMoreFailed = false,
    this.refreshFailures = 0,
  });

  final ActivityStatus status;
  final ActivityFilter filter;

  /// The search the rows match, trimmed. Empty means no search.
  final String search;

  /// Headers and rows, newest first.
  final List<ActivityEntry> entries;

  /// Only for All and Sent without a search; null otherwise.
  final MonthSummary? summary;

  /// createdAt of the last row: the next page starts before it.
  final DateTime? cursor;

  /// False once a page comes back short: there's nothing older.
  final bool hasMore;

  /// A next page is loading: the spinner at the bottom.
  final bool loadingMore;

  /// The last next page failed: "Try again" at the bottom.
  final bool loadMoreFailed;

  /// Goes up when a pull-to-refresh fails with rows on screen, so the page
  /// can show a snack bar each time. Same idea as on Home.
  final int refreshFailures;

  /// No rows because of a chip or a search, rather than no history at all.
  bool get isFiltered => filter != ActivityFilter.all || search.isNotEmpty;

  ActivityState copyWith({
    ActivityStatus? status,
    ActivityFilter? filter,
    String? search,
    List<ActivityEntry>? entries,
    MonthSummary? Function()? summary,
    DateTime? Function()? cursor,
    bool? hasMore,
    bool? loadingMore,
    bool? loadMoreFailed,
    int? refreshFailures,
  }) {
    return ActivityState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      search: search ?? this.search,
      entries: entries ?? this.entries,
      summary: summary != null ? summary() : this.summary,
      cursor: cursor != null ? cursor() : this.cursor,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      refreshFailures: refreshFailures ?? this.refreshFailures,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ActivityState &&
      other.status == status &&
      other.filter == filter &&
      other.search == search &&
      listEquals(other.entries, entries) &&
      other.summary == summary &&
      other.cursor == cursor &&
      other.hasMore == hasMore &&
      other.loadingMore == loadingMore &&
      other.loadMoreFailed == loadMoreFailed &&
      other.refreshFailures == refreshFailures;

  @override
  int get hashCode => Object.hash(
    status,
    filter,
    search,
    Object.hashAll(entries),
    summary,
    cursor,
    hasMore,
    loadingMore,
    loadMoreFailed,
    refreshFailures,
  );

  // Short on purpose: the observer logs states, and searches and amounts
  // don't belong in logs.
  @override
  String toString() =>
      'ActivityState($status, $filter, ${entries.length} entries, '
      'hasMore: $hasMore, loadingMore: $loadingMore)';
}
