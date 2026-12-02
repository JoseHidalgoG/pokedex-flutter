import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

const _pumpStep = Duration(milliseconds: 100);
const _defaultPatience = Duration(seconds: 10);

extension WaitingForTheApp on WidgetTester {
  Future<void> pumpUntil(
    FutureOr<bool> Function() condition, {
    required String description,
    Object? Function()? currentState,
    Duration patience = _defaultPatience,
  }) async {
    final deadline = DateTime.now().add(patience);
    while (!await condition()) {
      if (DateTime.now().isAfter(deadline)) {
        final shown = currentState == null ? '' : '; se ve ${currentState()}';
        throw TestFailure(
          'No se cumplió en ${patience.inSeconds} s: $description$shown',
        );
      }
      await pump(_pumpStep);
    }
  }

  Future<void> pumpUntilFound(
    Finder finder, {
    Duration patience = _defaultPatience,
  }) {
    return pumpUntil(
      () => any(finder),
      description: 'aparece ${finder.describeMatch(Plurality.one)}',
      patience: patience,
    );
  }

  Future<void> pumpUntilGone(
    Finder finder, {
    Duration patience = _defaultPatience,
  }) {
    return pumpUntil(
      () => !any(finder),
      description: 'desaparece ${finder.describeMatch(Plurality.one)}',
      patience: patience,
    );
  }
}
