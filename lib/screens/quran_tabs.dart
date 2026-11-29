import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Last tab: the wake-lock switch and the two mushaf styles.
class WaysTab extends StatelessWidget {
  const WaysTab({
    super.key,
    required this.ways,
    required this.keepAwake,
    required this.onKeepAwakeChanged,
    required this.onWaySelected,
  });

  final List ways;
  final bool keepAwake;
  final ValueChanged<bool> onKeepAwakeChanged;
  final ValueChanged<int> onWaySelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          value: keepAwake,
          secondary: const Icon(Icons.screen_lock_portrait),
          title: const Text('إبقاء الشاشة مضيئة'),
          onChanged: onKeepAwakeChanged,
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: ways.length,
            itemBuilder: (context, index) {
              final way = ways[index];
              return ListTile(
                title: Text('$way'),
                onTap: () {
                  Navigator.pop(context);
                  onWaySelected(index);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Bookmarks tab with JSON export/import and jumps to saved pages or ayahs.
class BookmarksTab extends StatelessWidget {
  const BookmarksTab({
    super.key,
    required this.version,
    required this.pages,
    required this.ayahs,
    required this.onExport,
    required this.onImport,
    required this.onPageSelected,
    required this.onAyahSelected,
    required this.pageOfAyah,
    required this.chapterName,
  });

  /// Bumped by the parent when bookmarks change while this sheet is open.
  final ValueListenable<int> version;
  final List<int> pages;
  final List<String> ayahs;
  final VoidCallback onExport;
  final VoidCallback onImport;
  final ValueChanged<int> onPageSelected;
  final void Function(int page, int surah, int ayah) onAyahSelected;
  final int? Function(int surah, int ayah) pageOfAyah;
  final String Function(int surah) chapterName;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: version,
      builder: (context, _, __) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final sortedPages = List<int>.from(pages)..sort();
    final sortedAyahs = List<String>.from(ayahs)..sort((a, b) {
      final aParts = a.split(':').map(int.parse).toList();
      final bParts = b.split(':').map(int.parse).toList();
      return aParts[0] != bParts[0]
          ? aParts[0] - bParts[0]
          : aParts[1] - bParts[1];
    });

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onExport,
                  icon: const Icon(Icons.ios_share, size: 18),
                  label: const Text('تصدير'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onImport,
                  icon: const Icon(Icons.file_upload, size: 18),
                  label: const Text('استيراد'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: sortedPages.isEmpty && sortedAyahs.isEmpty
              ? const Center(child: Text('لا توجد محفوظات بعد'))
              : ListView(
                  children: [
                    if (sortedPages.isNotEmpty) ...[
                      _sectionHeader('الصفحات المحفوظة'),
                      ...sortedPages.map((page) => ListTile(
                            title: Text('الصفحة $page'),
                            onTap: () {
                              Navigator.pop(context);
                              onPageSelected(page);
                            },
                          )),
                    ],
                    if (sortedAyahs.isNotEmpty) ...[
                      _sectionHeader('الآيات المحفوظة'),
                      ...sortedAyahs.map((key) {
                        final parts = key.split(':');
                        final surah = int.parse(parts[0]);
                        final ayah = int.parse(parts[1]);
                        final page = pageOfAyah(surah, ayah);
                        return ListTile(
                          leading: const Icon(Icons.bookmark, size: 20),
                          title: Text('الآية $ayah - ${chapterName(surah)}'),
                          subtitle: page != null ? Text('صفحة $page') : null,
                          onTap: () {
                            Navigator.pop(context);
                            if (page != null) {
                              onAyahSelected(page, surah, ayah);
                            }
                          },
                        );
                      }),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.black54,
          fontFamily: 'amiri',
        ),
      ),
    );
  }
}

/// Search field plus ayah results. [onResultSelected] returns whether the
/// parent could jump to the result, which controls the confirmation snackbar.
class SearchTab extends StatelessWidget {
  const SearchTab({
    super.key,
    required this.controller,
    required this.results,
    required this.onQueryChanged,
    required this.onResultSelected,
  });

  final TextEditingController controller;
  final List results;
  final ValueChanged<String> onQueryChanged;
  final bool Function(dynamic ayah) onResultSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'ابحث ...',
              border: OutlineInputBorder(),
            ),
            onChanged: onQueryChanged,
          ),
          Expanded(child: _results(context)),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    if (results.isEmpty) {
      return const Center(child: Text('لم يتم العثور على نتائج'));
    }
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final ayah = results[index];
        return Column(
          children: [
            ListTile(
              title: Text(ayah["aya_text_emlaey"].replaceAll('\n', ' '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black,
                  )),
              subtitle: Text(
                  '${ayah["sura_name_ar"]} / ص  ${ayah["page"]} / آية ${ayah["aya_no"]}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.black,
                  )),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              onTap: () {
                final surahName = ayah["sura_name_ar"];
                final ayahNo = ayah["aya_no"];
                Navigator.of(context).pop();
                if (onResultSelected(ayah)) {
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('$surahName - آية $ayahNo'),
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  });
                }
              },
            ),
            const Divider(
              color: Colors.grey,
              thickness: 1,
            ),
          ],
        );
      },
    );
  }
}
