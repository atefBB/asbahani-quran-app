import 'package:asbahani/data/quran_assets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuranLocator.pageOfAyah', () {
    const ayahs = [
      {'sura_no': 1, 'aya_no': 5, 'page': 99},
      {'sura_no': 2, 'aya_no': 255, 'page': 42},
    ];

    test('uses the page index first', () {
      const locator = QuranLocator(
        pagesIndex: [
          [[2, 100, 200]],
          [[1, 1, 10]],
        ],
        ayahs: ayahs,
      );

      expect(locator.pageOfAyah(2, 150), 1);
      expect(locator.pageOfAyah(1, 5), 2);
    });

    test('falls back to the full ayah list', () {
      const locator = QuranLocator(
        pagesIndex: [
          [[1, 1, 2]],
        ],
        ayahs: ayahs,
      );

      expect(locator.pageOfAyah(2, 255), 42);
    });

    test('returns null for an unknown ayah', () {
      const locator = QuranLocator(
        pagesIndex: <dynamic>[],
        ayahs: ayahs,
      );

      expect(locator.pageOfAyah(3, 1), isNull);
    });
  });
}
