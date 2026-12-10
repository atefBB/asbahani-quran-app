import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'helpers/page_manifest.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every Asbahani page decodes from its bundled WebP', () async {
    final count = quranPageCount();
    final directory = Directory('assets/quran_pages');
    final stalePngs = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.png'))
        .map((file) => file.path)
        .toList();
    expect(stalePngs, isEmpty, reason: 'PNG pages should be replaced by WebP');

    for (var page = 1; page <= count; page++) {
      final file = File('assets/quran_pages/$page.webp');
      expect(file.existsSync(), isTrue,
          reason: 'missing Asbahani page $page');

      final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
      final frame = await codec.getNextFrame();
      expect(frame.image.width, greaterThan(0),
          reason: 'page $page decoded with no width');
      expect(frame.image.height, greaterThan(0),
          reason: 'page $page decoded with no height');
      frame.image.dispose();
      codec.dispose();
    }
  });
}
