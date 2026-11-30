import 'dart:convert';
import 'dart:io';

/// Reads the declared page count from the bundled page index. Tests use this
/// instead of a literal 604 so they track the assets when pages are added or
/// removed.
int quranPageCount() {
  final decoded = jsonDecode(
        File('assets/quran-pages-index.json').readAsStringSync(),
      ) as Map<String, dynamic>;
  final count = decoded['pageCount'] as int;
  final pages = decoded['pages'] as List;
  if (count != pages.length) {
    throw StateError(
      'pageCount ($count) does not match the indexed pages (${pages.length})',
    );
  }
  return count;
}
