import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex_flutter/core/share/capture_png.dart';

void main() {
  testWidgets('rejects invalid pixel ratio', (tester) async {
    await expectLater(
      capturePng(GlobalKey(), pixelRatio: 0),
      throwsArgumentError,
    );
  });
  testWidgets('rejects missing boundary', (tester) async {
    final future = expectLater(capturePng(GlobalKey()), throwsStateError);
    await tester.pump();
    await future;
  });
}
