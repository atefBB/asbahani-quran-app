import 'dart:convert';

import 'package:flutter/services.dart';

/// Loads the three JSON assets shared by the reader, menu and search.
class QuranAssets {
  QuranAssets._();

  // `cache: false` matters on retry: a failed load would otherwise stay cached
  // in rootBundle and the error overlay's retry button could never recover.
  static Future<List<dynamic>> ayahs() async {
    final response =
        await rootBundle.loadString('assets/quran.json', cache: false);
    return jsonDecode(response) as List<dynamic>;
  }

  static Future<List<dynamic>> chapters() async {
    final response =
        await rootBundle.loadString('assets/chapters.json', cache: false);
    final decoded = jsonDecode(response) as List<dynamic>;
    return decoded.toList();
  }

  static Future<List> pagesIndex() async {
    final response = await rootBundle
        .loadString('assets/quran-pages-index.json', cache: false);
    final data = jsonDecode(response) as Map<String, dynamic>;
    return data['pages'] as List;
  }
}

/// Finds the mushaf page that contains a given ayah.
///
/// The per-page index is checked first; the full ayah list is the fallback for
/// any ayah missing from it.
class QuranLocator {
  const QuranLocator({
    required this.pagesIndex,
    required this.ayahs,
  });

  final List pagesIndex;
  final List<dynamic> ayahs;

  int? pageOfAyah(int surah, int ayah) {
    for (var i = 0; i < pagesIndex.length; i++) {
      final segments = pagesIndex[i] as List;
      for (final segment in segments) {
        final parts = segment as List;
        final s = parts[0] as int;
        final start = parts[1] as int;
        final end = parts[2] as int;
        if (s == surah && ayah >= start && ayah <= end) {
          return i + 1;
        }
      }
    }
    for (final item in ayahs) {
      if (item['sura_no'] == surah && item['aya_no'] == ayah) {
        return item['page'] as int;
      }
    }
    return null;
  }
}
