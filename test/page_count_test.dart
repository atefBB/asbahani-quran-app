import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'helpers/page_manifest.dart';

void main() {
  test('declared page count matches both bundled mushaf styles', () {
    final count = quranPageCount();
    expect(count, greaterThan(0));

    for (var page = 1; page <= count; page++) {
      final webp = File('assets/quran_pages/$page.webp');
      final vec = File('assets/azrak/$page.svg.vec');
      expect(webp.existsSync(), isTrue,
          reason: 'missing Asbahani page $page');
      expect(vec.existsSync(), isTrue,
          reason: 'missing Warsh page $page');
    }
  });
}
