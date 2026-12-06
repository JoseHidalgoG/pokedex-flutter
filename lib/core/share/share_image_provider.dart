import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

typedef ShareImage = Future<void> Function(
  Uint8List png, {
  required String filename,
  Rect? origin,
});

final shareImageProvider = Provider<ShareImage>(
  (ref) => (png, {required filename, origin}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: filename)],
        fileNameOverrides: [filename],
        sharePositionOrigin: origin,
      ),
    );
  },
);
