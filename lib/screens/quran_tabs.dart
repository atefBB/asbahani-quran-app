import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Last tab: the wake-lock switch and the available mushaf styles.
class WaysTab extends StatelessWidget {
  const WaysTab({
    super.key,
    required this.ways,
    required this.activeIndex,
    required this.keepAwake,
    required this.onKeepAwakeChanged,
    required this.onWaySelected,
  });

  final List ways;
  final int activeIndex;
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
              final selected = index == activeIndex;
              return ListTile(
                leading: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Colors.black45,
                ),
                title: Text('$way'),
                selected: selected,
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
    required this.textOfAyah,
    required this.onCopyAyah,
    required this.onShareAyah,
    required this.onRemoveAyah,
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
  final String Function(int surah, int ayah) textOfAyah;
  final void Function(int surah, int ayah) onCopyAyah;
  final void Function(int surah, int ayah) onShareAyah;
  final void Function(int surah, int ayah) onRemoveAyah;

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
                        final text = textOfAyah(surah, ayah);
                        final details = [
                          if (page != null) 'صفحة $page',
                          if (text.isNotEmpty) text,
                        ].join(' • ');
                        return ListTile(
                          leading: const Icon(Icons.bookmark, size: 20),
                          title: Text('الآية $ayah - ${chapterName(surah)}'),
                          subtitle: details.isEmpty
                              ? null
                              : Text(
                                  details,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11),
                                ),
                          trailing: PopupMenuButton<String>(
                            tooltip: 'إجراءات',
                            onSelected: (action) {
                              if (action == 'copy') {
                                onCopyAyah(surah, ayah);
                              } else if (action == 'share') {
                                onShareAyah(surah, ayah);
                              } else if (action == 'remove') {
                                _confirmRemoveAyah(
                                    context, surah, ayah, onRemoveAyah);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'copy',
                                child: Row(
                                  children: [
                                    Icon(Icons.copy, size: 20),
                                    SizedBox(width: 12),
                                    Text('نسخ الآية'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'share',
                                child: Row(
                                  children: [
                                    Icon(Icons.share, size: 20),
                                    SizedBox(width: 12),
                                    Text('مشاركة الآية'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'remove',
                                child: Row(
                                  children: [
                                    Icon(Icons.bookmark_remove, size: 20),
                                    SizedBox(width: 12),
                                    Text('إزالة الحفظ'),
                                  ],
                                ),
                              ),
                            ],
                          ),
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

  Future<void> _confirmRemoveAyah(
    BuildContext context,
    int surah,
    int ayah,
    void Function(int surah, int ayah) onRemove,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إزالة الآية من المحفوظات؟'),
        content: Text('${chapterName(surah)} - الآية $ayah'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );
    if (confirmed == true) onRemove(surah, ayah);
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

/// Search field plus ayah results.
///
/// The query is debounced and the result list lives here, so typing does not
/// rebuild the reader or run the 6,236-ayah scan on every keystroke.
class SearchTab extends StatefulWidget {
  const SearchTab({
    super.key,
    required this.controller,
    required this.search,
    required this.onResultSelected,
    required this.onToggleBookmark,
    required this.onCopyAyah,
    required this.onShareAyah,
    required this.bookmarkedAyahs,
  });

  final TextEditingController controller;
  final List<dynamic> Function(String query) search;
  final bool Function(dynamic ayah) onResultSelected;
  final bool Function(dynamic ayah) onToggleBookmark;
  final void Function(int surah, int ayah) onCopyAyah;
  final void Function(int surah, int ayah) onShareAyah;
  final Set<String> bookmarkedAyahs;

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  static const _debounce = Duration(milliseconds: 250);

  Timer? _timer;
  List<dynamic> _results = const <dynamic>[];
  late Set<String> _bookmarked;
  String _query = '';
  bool _pending = false;

  @override
  void initState() {
    super.initState();
    _bookmarked = Set<String>.of(widget.bookmarkedAyahs);
    _query = widget.controller.text.trim();
    if (_query.isNotEmpty) {
      _results = widget.search(_query);
    }
  }

  @override
  void didUpdateWidget(SearchTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.bookmarkedAyahs, widget.bookmarkedAyahs)) {
      _bookmarked = Set<String>.of(widget.bookmarkedAyahs);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    final query = value.trim();
    _timer?.cancel();
    if (query.isEmpty) {
      setState(() {
        _query = '';
        _results = const <dynamic>[];
        _pending = false;
      });
      return;
    }
    setState(() {
      _query = query;
      _pending = true;
    });
    _timer = Timer(_debounce, () {
      if (!mounted || _query != query) return;
      final results = widget.search(query);
      if (!mounted || _query != query) return;
      setState(() {
        _results = results;
        _pending = false;
      });
    });
  }

  void _clear() {
    _timer?.cancel();
    widget.controller.clear();
    setState(() {
      _query = '';
      _results = const <dynamic>[];
      _pending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Column(
        children: [
          TextField(
            controller: widget.controller,
            decoration: InputDecoration(
              hintText: 'ابحث ...',
              border: const OutlineInputBorder(),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'مسح البحث',
                      icon: const Icon(Icons.clear),
                      onPressed: _clear,
                    ),
            ),
            onChanged: _onChanged,
          ),
          if (_query.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
              child: Row(
                children: [
                  Text(
                    _pending ? 'جارٍ البحث…' : '${_results.length} نتيجة',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clear,
                    child: const Text('مسح'),
                  ),
                ],
              ),
            ),
          Expanded(child: _resultsView(context)),
        ],
      ),
    );
  }

  Widget _resultsView(BuildContext context) {
    if (_query.isEmpty) {
      return const Center(child: Text('اكتب كلمة للبحث في الآيات'));
    }
    if (_pending && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) {
      return const Center(child: Text('لم يتم العثور على نتائج'));
    }
    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final ayah = _results[index];
        final surah = ayah['sura_no'] as int;
        final ayahNo = ayah['aya_no'] as int;
        final key = '$surah:$ayahNo';
        final bookmarked = _bookmarked.contains(key);
        return Column(
          children: [
            ListTile(
              leading: Icon(
                bookmarked ? Icons.bookmark : Icons.bookmark_border,
                size: 20,
                color: bookmarked ? Colors.blue : Colors.black45,
              ),
              title: Text(
                  ayah['aya_text_emlaey'].replaceAll('\n', ' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
              trailing: PopupMenuButton<String>(
                tooltip: 'إجراءات',
                onSelected: (action) {
                  switch (action) {
                    case 'bookmark':
                      final added = widget.onToggleBookmark(ayah);
                      if (!mounted) return;
                      setState(() {
                        if (added) {
                          _bookmarked.add(key);
                        } else {
                          _bookmarked.remove(key);
                        }
                      });
                    case 'copy':
                      widget.onCopyAyah(surah, ayahNo);
                    case 'share':
                      widget.onShareAyah(surah, ayahNo);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'bookmark',
                    child: Row(
                      children: [
                        Icon(
                          bookmarked ? Icons.bookmark : Icons.bookmark_border,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(bookmarked ? 'إزالة الحفظ' : 'حفظ الآية'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'copy',
                    child: Row(
                      children: [
                        Icon(Icons.copy, size: 20),
                        SizedBox(width: 12),
                        Text('نسخ الآية'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'share',
                    child: Row(
                      children: [
                        Icon(Icons.share, size: 20),
                        SizedBox(width: 12),
                        Text('مشاركة الآية'),
                      ],
                    ),
                  ),
                ],
              ),
              onTap: () {
                Navigator.of(context).pop();
                widget.onResultSelected(ayah);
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

