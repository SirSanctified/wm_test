import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

// Event transformers decide what happens when an event arrives while the
// handler for the previous one is still running. Bloc's default runs them
// all at once (concurrent). bloc_concurrency isn't on the allowed package
// list, so these live here.
//
// A transformer applies to one on<E> handler. To make a whole bloc
// sequential, register a single handler for the sealed base event.

/// One at a time, in order. asyncExpand waits for each handler to finish.
EventTransformer<E> sequential<E>() =>
    (events, mapper) => events.asyncExpand(mapper);

/// Ignore new events while a handler is running: submit buttons.
EventTransformer<E> droppable<E>() => _oneAtATime(restart: false);

/// A new event cancels the running handler: search as you type. Bloc then
/// ignores the old handler's emits. Check emit.isDone after any await, so
/// the old handler stops doing work too.
EventTransformer<E> restartable<E>() => _oneAtATime(restart: true);

EventTransformer<E> _oneAtATime<E>({required bool restart}) {
  return (events, mapper) {
    StreamSubscription<E>? source;
    StreamSubscription<E>? running;
    var sourceDone = false;
    late final StreamController<E> out;

    out = StreamController<E>(
      sync: true,
      onListen: () {
        source = events.listen(
          (event) {
            if (running != null) {
              if (!restart) return; // droppable: busy, so skip it
              running?.cancel(); // restartable: stop the old one
            }
            late final StreamSubscription<E> current;
            current = mapper(event).listen(
              out.add,
              onError: out.addError,
              onDone: () {
                if (identical(running, current)) running = null;
                if (sourceDone && running == null) out.close();
              },
            );
            running = current;
          },
          onError: out.addError,
          onDone: () {
            sourceDone = true;
            if (running == null) out.close();
          },
        );
      },
      onCancel: () async {
        await running?.cancel();
        await source?.cancel();
      },
    );
    return out.stream;
  };
}
