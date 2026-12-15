part of 'activity_bloc.dart';

sealed class ActivityEvent {
  const ActivityEvent();
}

/// Events that load a fresh first page. They share one restartable handler,
/// so the newest always wins: tapping a chip while a search is loading
/// cancels the search.
sealed class ActivityQueryEvent extends ActivityEvent {
  const ActivityQueryEvent();
}

/// The page opened.
final class ActivityStarted extends ActivityQueryEvent {
  const ActivityStarted();
}

final class ActivityFilterChanged extends ActivityQueryEvent {
  const ActivityFilterChanged(this.filter);

  final ActivityFilter filter;
}

/// Sent on every keystroke. The bloc waits a moment before searching, so
/// typing "mum" makes one request, not three.
final class ActivitySearchChanged extends ActivityQueryEvent {
  const ActivitySearchChanged(this.text);

  final String text;
}

/// Try again on the error card.
final class ActivityRetried extends ActivityQueryEvent {
  const ActivityRetried();
}

/// Pull to refresh. Not const: each one carries its own [done] future,
/// which RefreshIndicator waits on to hide its spinner.
final class ActivityRefreshed extends ActivityQueryEvent {
  ActivityRefreshed();

  final Completer<void> _done = Completer<void>();

  /// Completes when this refresh finishes, fails, or is replaced.
  Future<void> get done => _done.future;

  void _finish() {
    if (!_done.isCompleted) _done.complete();
  }
}

/// The list is close to its end. Has its own droppable handler: scrolling
/// sends this many times, and only the first one while a page is loading
/// does anything.
final class ActivityNextPageRequested extends ActivityEvent {
  const ActivityNextPageRequested();
}
