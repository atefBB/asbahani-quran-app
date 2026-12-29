import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:dartarabic/dartarabic.dart';
import 'dart:async';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:asbahani/data/app_preferences.dart';
import 'package:asbahani/data/ayah_search.dart';
import 'package:asbahani/data/bookmark_transfer.dart';
import 'package:asbahani/data/page_data.dart';
import 'package:asbahani/data/ayah_geometry.dart';
import 'package:asbahani/data/page_prefetch.dart';
import 'package:asbahani/data/persistence_error_reporter.dart';
import 'package:asbahani/data/quran_assets.dart';
import 'package:asbahani/data/quran_navigation.dart';
import 'package:asbahani/data/reader_bootstrap.dart';
import 'package:asbahani/data/reader_preferences.dart';
import 'package:asbahani/data/mushaf_style.dart';
import 'package:asbahani/screens/quran_menu_tab.dart';
import 'package:asbahani/screens/quran_tabs.dart';
import 'package:asbahani/widgets/quran_page_image.dart';
import 'package:asbahani/widgets/reader_chrome.dart';

class QuranPage extends StatefulWidget {
  const QuranPage({super.key});

  @override
  State<QuranPage> createState() => _QuranPageState();
}


class _QuranPageState extends State<QuranPage> {
  TextEditingController searchController = TextEditingController();
  dynamic _pageController;
  final ReaderBootstrap _bootstrap = const ReaderBootstrap();
  late final PersistenceErrorReporter _persistenceErrors;
  String? _loadError;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _persistenceErrors = PersistenceErrorReporter(show: _showMessage);
    initialization();
  }

  // Filled from the page index during bootstrap; the first frame sits behind
  // the splash screen, so no literal page count is needed here.
  int totalPagesNumber = 0;
  List<dynamic> quran = [];
  List chapters = [];
  List quranPagesIndex = [];
  List<int> bookmarks = [];
  List<String> ayahBookmarks = [];
  // The bottom sheet has its own element tree, so parent setState alone does
  // not rebuild the open bookmarks tab after an import.
  final ValueNotifier<int> _bookmarksVersion = ValueNotifier<int>(0);
  final Map<String, AyahPageGeometry> _ayahGeometryCache = {};
  final PagePrefetchController _pagePrefetch =
      PagePrefetchController(totalPages: 0);
  AyahSearchIndex? _ayahSearchIndex;
  Map<String, String> _ayahTexts = const {};
  bool _keepAwake = true;
  int? _highlightAyahPage;
  String? _highlightAyahKey;
  AyahPageGeometry? _highlightGeometry;
  int _navigationGeneration = 0;
  List ways = [
    "مصحف مجمع الملك فهد (ورش من طريق الأزرق)",
    "مصحف الأصبهاني إعداد علي صالح",
    "مصحف مجمع الملك فهد (قالون)"
  ];
  int activeWayIndex = 1; // asbahani

  MushafStyle get _style => MushafStyle.fromIndex(activeWayIndex);

  // Focus mode hides the page chrome without leaving this PageView. Enter by
  // swiping up from the bottom edge; exit by swiping down from the top edge.
  bool _focusMode = false;
  bool _focusHintSeen = false;
  bool _showFocusHint = false;
  bool _focusControlsVisible = false;
  double _focusDragDistance = 0;
  Timer? _focusPillTimer;
  Timer? _focusHintTimer;

  @override
  void dispose() {
    _focusPillTimer?.cancel();
    _focusHintTimer?.cancel();
    searchController.dispose();
    _bookmarksVersion.dispose();
    _pagePrefetch.dispose();
    super.dispose();
  }

  /// Loads assets and preferences in one place so failures can be reported
  /// instead of surfacing as unhandled async exceptions.
  Future<void> _bootstrapReader({bool jumpToPage = true}) async {
    try {
      final snapshot = await _bootstrap.load();
      if (!mounted) return;
      _applySnapshot(snapshot, jumpToPage: jumpToPage);
      if (snapshot.preferencesError != null) {
        _showMessage('تعذّر تحميل الإعدادات والمحفوظات');
      }
    } finally {
      FlutterNativeSplash.remove();
    }
  }

  void _applySnapshot(ReaderSnapshot snapshot, {required bool jumpToPage}) {
    final prefs = snapshot.preferences;
    final currentPage = jumpToPage
        ? prefs.lastOpenedPage
        : (_pageController.hasClients
            ? (_pageController.page?.round() ?? 0) + 1
            : 1);

    final pageCount = snapshot.hasEssentialData ? snapshot.pageCount : 0;
    final ayahTexts = <String, String>{
      for (final row in snapshot.ayahs)
        '${row['sura_no']}:${row['aya_no']}': (row['aya_text_emlaey'] as String? ??
                '')
            .replaceAll('\n', ' ')
            .trim(),
    };
    setState(() {
      if (snapshot.hasEssentialData) {
        quran = snapshot.ayahs;
        chapters = snapshot.chapters;
        quranPagesIndex = snapshot.pagesIndex;
        _ayahSearchIndex = AyahSearchIndex(snapshot.ayahs);
        _ayahTexts = ayahTexts;
        _loadError = null;
      } else {
        _loadError = 'تعذّر تحميل بيانات المصحف';
      }
      totalPagesNumber = pageCount;
      _pagePrefetch.totalPages = pageCount;
      bookmarks = prefs.bookmarks;
      ayahBookmarks = prefs.ayahBookmarks;
      activeWayIndex = prefs.activeWayIndex;
      _focusHintSeen = prefs.focusHintSeen;
      _keepAwake = prefs.keepAwake;
      _retrying = false;
    });

    if (jumpToPage && snapshot.hasEssentialData) {
      final page = prefs.lastOpenedPage.clamp(1, pageCount).toInt();
      // Wait for the rebuild with the derived itemCount before jumping; with
      // an empty PageView the controller would clamp the target to page 1.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pageController.jumpToPage(page - 1);
      });
    }
    if (snapshot.hasEssentialData) _prefetchNeighbors(currentPage);
  }

  Future<void> _retryBootstrap() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    await _bootstrapReader(jumpToPage: false);
  }

  Future<void> _saveActiveWayIndex(int newActiveWayIndex) async {
    if (!mounted) return;
    setState(() {
      activeWayIndex = newActiveWayIndex;
      // Highlight geometry belongs to one mushaf's polygon layer.
      _highlightAyahPage = null;
      _highlightAyahKey = null;
      _highlightGeometry = null;
    });
    final current = _pageController.hasClients
        ? _pageController.page?.round() ?? 0
        : 0;
    _prefetchNeighbors(current + 1);
    await _persistenceErrors.run(
      'way',
      'تعذّر حفظ نوع المصحف',
      () => ReaderPreferences.setActiveWayIndex(newActiveWayIndex),
    );
  }

  Future<void> _setKeepAwake(bool enabled) async {
    setState(() => _keepAwake = enabled);
    await _persistenceErrors.run(
      'wake',
      'تعذّر حفظ إعداد الإضاءة',
      () => AppPreferences.setKeepAwake(enabled),
    );
    try {
      if (enabled) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Unsupported platforms keep their default behaviour.
    }
  }

  Future<bool> _saveBookmarks() => _persist(
        'bookmarks',
        'تعذّر حفظ المحفوظات',
        () => ReaderPreferences.setBookmarks(bookmarks),
      );

  Future<bool> _saveAyahBookmarks() => _persist(
        'ayahBookmarks',
        'تعذّر حفظ المحفوظات',
        () => ReaderPreferences.setAyahBookmarks(ayahBookmarks),
      );

  Future<bool> _persist(
    String key,
    String message,
    Future<void> Function() write,
  ) =>
      _persistenceErrors.run(key, message, write);

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textAlign: TextAlign.center),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Exports page and ayah bookmarks together as one JSON file. XFile.fromData
  /// keeps this working on web and desktop too, without a temp directory.
  Future<void> _exportBookmarks() async {
    try {
      final json = BookmarkTransfer.encode(BookmarkData(
        pages: bookmarks,
        ayahs: ayahBookmarks,
      ));
      final stamp =
          DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final file = XFile.fromData(
        utf8.encode(json),
        name: 'asbahani-bookmarks-$stamp.json',
        mimeType: 'application/json',
      );
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'محفوظات الأصبهاني',
        ),
      );
      if (result.status == ShareResultStatus.success) {
        _showMessage('تم تصدير المحفوظات');
      }
    } catch (_) {
      _showMessage('تعذّر تصدير المحفوظات');
    }
  }

  /// Picks a JSON file and merges its bookmarks into the current ones.
  Future<void> _importBookmarks() async {
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (picked == null) return; // user cancelled
      final bytes = picked.files.single.bytes;
      if (bytes == null) {
        _showMessage('تعذّر قراءة الملف');
        return;
      }

      final parsed = BookmarkTransfer.decode(utf8.decode(bytes));
      final merged = BookmarkTransfer.merge(
        BookmarkData(pages: bookmarks, ayahs: ayahBookmarks),
        parsed.bookmarks,
      );
      if (merged.isEmpty) {
        _showMessage('المحفوظات في الملف موجودة بالفعل');
        return;
      }

      setState(() {
        bookmarks = merged.bookmarks.pages;
        ayahBookmarks = merged.bookmarks.ayahs;
      });
      _bookmarksVersion.value++;
      final saved = await Future.wait([
        _saveBookmarks(),
        _saveAyahBookmarks(),
      ]);
      if (!saved.every((ok) => ok)) return; // reporter already showed the error

      final skipped = parsed.skipped > 0
          ? ' (تم تجاهل ${parsed.skipped} إدخال غير صالح)'
          : '';
      _showMessage(
          'تم استيراد ${merged.addedPages} صفحة و ${merged.addedAyahs} آية$skipped');
    } on FormatException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('تعذّر استيراد المحفوظات');
    }
  }

  bool _toggleAyahBookmark(int surah, int ayah) {
    final key = '$surah:$ayah';
    final added = !ayahBookmarks.contains(key);
    setState(() {
      if (added) {
        ayahBookmarks.add(key);
      } else {
        ayahBookmarks.remove(key);
        if (_highlightAyahKey == key) {
          _highlightAyahPage = null;
          _highlightAyahKey = null;
          _highlightGeometry = null;
        }
      }
      _saveAyahBookmarks();
    });
    _bookmarksVersion.value++;
    final surahName = _chapterName(surah);
    final message = added
        ? 'تم حفظ الآية $ayah من $surahName'
        : 'تم إزالة الآية من المحفوظات';
    _showMessage(message);
    return added;
  }

  void _removeAyahBookmark(int surah, int ayah) {
    if (!ayahBookmarks.contains('$surah:$ayah')) return;
    _toggleAyahBookmark(surah, ayah);
  }

  void _setAyahHighlight(int page, int surah, int ayah, AyahPageGeometry geometry) {
    setState(() {
      _highlightAyahPage = page;
      _highlightAyahKey = '$surah:$ayah';
      _highlightGeometry = geometry;
    });
  }

  void _clearAyahHighlight() {
    setState(() {
      _highlightAyahPage = null;
      _highlightAyahKey = null;
      _highlightGeometry = null;
    });
  }

  AyahHighlight? _highlightFor(int page) {
    if (_highlightAyahPage != page ||
        _highlightAyahKey == null ||
        _highlightGeometry == null ||
        !_style.isVector) {
      return null;
    }
    final parts = _highlightAyahKey!.split(':');
    return AyahHighlight(
      geometry: _highlightGeometry!,
      surah: int.parse(parts[0]),
      ayah: int.parse(parts[1]),
    );
  }

  String _chapterName(int surah) {
    try {
      final chapter = chapters
          .cast<Map<String, dynamic>>()
          .firstWhere((c) => c['id'] == surah);
      return DartArabic.stripTashkeel(chapter['name_ar'] as String);
    } catch (_) {
      return 'سورة $surah';
    }
  }

  String _textOfAyah(int surah, int ayah) =>
      _ayahTexts['$surah:$ayah'] ?? '';

  String _ayahLabel(int surah, int ayah) =>
      '${_chapterName(surah)} - الآية $ayah';

  String _ayahShareText(int surah, int ayah) {
    final text = _textOfAyah(surah, ayah);
    final page = _pageOfAyah(surah, ayah);
    return [
      if (text.isNotEmpty) text,
      '${_ayahLabel(surah, ayah)}${page == null ? '' : ' • صفحة $page'}',
      'من تطبيق الأصبهاني',
    ].join('\n');
  }

  Future<void> _copyAyah(int surah, int ayah) async {
    await Clipboard.setData(
      ClipboardData(text: _ayahShareText(surah, ayah)),
    );
    _showMessage('تم نسخ الآية');
  }

  Future<void> _shareAyah(int surah, int ayah) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: _ayahShareText(surah, ayah),
          subject: _ayahLabel(surah, ayah),
        ),
      );
    } catch (_) {
      _showMessage('تعذّر مشاركة الآية');
    }
  }

  bool _toggleBookmarkFromResult(dynamic ayah) => _toggleAyahBookmark(
        ayah['sura_no'] as int,
        ayah['aya_no'] as int,
      );

  /// Jumps to an ayah from search or the bookmark list. Asbahani pages have no
  /// ayah geometry, so the detail card supplies the text and location there;
  /// vector pages (Warsh and Qaloon) still get the inline highlight.
  Future<void> _openAyah(int page, int surah, int ayah) async {
    await _focusSurah(page, surah, ayah: ayah);
    if (!mounted || _style.isVector) return;
    _showAyahDetail(surah, ayah, page);
  }

  void _showAyahDetail(int surah, int ayah, int page) {
    final text = _textOfAyah(surah, ayah);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              final saved = ayahBookmarks.contains('$surah:$ayah');
              return SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_chapterName(surah)} • الآية $ayah',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            'صفحة $page',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.black54,
                            ),
                          ),
                          IconButton(
                            tooltip: 'إغلاق',
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () => Navigator.pop(sheetContext),
                          ),
                        ],
                      ),
                      if (text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          text,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 19,
                            fontFamily: 'amiri',
                            height: 1.8,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () {
                              _toggleAyahBookmark(surah, ayah);
                              setSheetState(() {});
                            },
                            icon: Icon(
                              saved ? Icons.bookmark : Icons.bookmark_border,
                              size: 18,
                            ),
                            label: Text(saved ? 'إزالة الحفظ' : 'حفظ الآية'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _copyAyah(surah, ayah),
                            icon: const Icon(Icons.copy, size: 18),
                            label: const Text('نسخ'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _shareAyah(surah, ayah),
                            icon: const Icon(Icons.share, size: 18),
                            label: const Text('مشاركة'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  int? _pageOfAyah(int surah, int ayah) => QuranLocator(
        pagesIndex: quranPagesIndex,
        ayahs: quran,
      ).pageOfAyah(surah, ayah);

  Future<AyahPageGeometry?> _ayahGeometryFor(int page) async {
    final style = _style;
    final jsonDir = style.ayahJsonDir;
    if (jsonDir == null) return null;
    final cacheKey = '$jsonDir:$page';
    final cached = _ayahGeometryCache[cacheKey];
    if (cached != null) {
      return cached;
    }
    try {
      final geometry = await AyahPageGeometry.load(page, jsonDir: jsonDir);
      _ayahGeometryCache[cacheKey] = geometry;
      return geometry;
    } catch (_) {
      return null;
    }
  }

  /// Opens a surah or ayah on the full mushaf page, highlighting the ayah
  /// when one is given. The base-page hit layer keeps the overlay aligned with
  /// the artwork; no cropped surah variants are used.
  Future<void> _focusSurah(
    int page,
    int surah, {
    int? ayah,
    bool jumpToPage = true,
  }) async {
    final generation = ++_navigationGeneration;
    AyahPageGeometry? geometry;
    if (ayah != null && _style.isVector) {
      geometry = await _ayahGeometryFor(page);
    }
    if (!mounted || generation != _navigationGeneration) return;

    setState(() {
      if (geometry == null || ayah == null) {
        _highlightAyahPage = null;
        _highlightAyahKey = null;
        _highlightGeometry = null;
      } else {
        _highlightAyahPage = page;
        _highlightAyahKey = '$surah:$ayah';
        _highlightGeometry = geometry;
      }
    });
    if (jumpToPage && _pageController.hasClients) {
      _pageController.jumpToPage(page - 1);
    }
  }

  void _gotoPage(int page) {
    _navigationGeneration++;
    _clearAyahHighlight();
    if (_pageController.hasClients) {
      _pageController.jumpToPage(page - 1);
    }
  }

  void _jumpToMenuEntry(QuranMenuEntry entry) {
    if (entry.section == QuranMenuSection.surah) {
      unawaited(_focusSurah(entry.page, entry.number));
    } else {
      _gotoPage(entry.page);
    }
  }

  Future<void> _handleAyahLongPress(
      int page, Offset position, Size size) async {
    if (!_style.isVector) return; // asbahani pages have no ayah polygons
    if (size.width <= 0 || size.height <= 0) return;
    final geometry = await _ayahGeometryFor(page);
    if (geometry == null || !mounted) return;
    final x = geometry.viewBox.left + position.dx / (size.width / geometry.viewBox.width);
    final y = geometry.viewBox.top + position.dy / (size.height / geometry.viewBox.height);
    final hit = geometry.findAt(x, y);
    if (hit != null) {
      final added = _toggleAyahBookmark(hit.surah, hit.ayah);
      if (added) {
        _setAyahHighlight(page, hit.surah, hit.ayah, geometry);
      } else {
        _clearAyahHighlight();
      }
    }
  }

  String _getHizbText(int page) {
    final currentPage = quranPages[page - 1];
    final hizb = currentPage.hizb;

    switch (currentPage.hizbQuarter % 4) {
      case 0:
        return '¾ الحزب $hizb';
      case 2:
        return '¼ الحزب $hizb';
      case 3:
        return '½ الحزب $hizb';
      default:
        return 'الحزب $hizb';
    }
  }

  void initialization() {
    // The splash stays up until the first bootstrap snapshot is applied.
    _pageController = PageController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrapReader());
    });
  }

  // Warm the neighbouring page assets. Waking the hit layers is separate:
  // they are small JSON files used only for ayah bookmarks/highlights.
  void _prefetchNeighbors(int page) {
    final style = _style;
    _pagePrefetch.update(page, style: style, context: context);
    if (style.isVector) {
      for (final neighbor in _pagePrefetch.neighbors) {
        unawaited(_ayahGeometryFor(neighbor));
      }
    }
  }

  String _quranHeaderSurahName(int page) {
    if (quranPagesIndex.length < page || chapters.isEmpty) {
      return '';
    }
    try {
      final lastSurahNumber =
          (quranPagesIndex[page - 1].last as List)[0] as int;
      final chapter = chapters
          .cast<Map<String, dynamic>>()
          .firstWhere((c) => c['id'] == lastSurahNumber);
      return DartArabic.stripTashkeel(chapter['name_ar'] as String);
    } catch (_) {
      return '';
    }
  }

  Widget _headerRow(int index) {
    return ReaderHeader(
      surahName: _quranHeaderSurahName(index + 1),
      hizb: _getHizbText(index + 1),
      onHizbTap: () => _showMenu(
        context,
        initialTabIndex: 0,
        initialMenuSection: QuranMenuSection.hizb,
      ),
      onSurahTap: () => _showMenu(
        context,
        initialTabIndex: 0,
        initialMenuSection: QuranMenuSection.surah,
      ),
    );
  }

  Widget _footerRow(int index) {
    return ReaderFooter(
      page: index + 1,
      onTap: () => _showQuickGoToPageDialog(context),
    );
  }

  void _setFocusMode(bool enabled) {
    if (_focusMode == enabled) return;
    _focusPillTimer?.cancel();
    _focusHintTimer?.cancel();

    setState(() {
      _focusMode = enabled;
      _focusControlsVisible = enabled;
      _showFocusHint = enabled && !_focusHintSeen;
    });

    if (!enabled) return;

    if (_showFocusHint) {
      _focusHintSeen = true;
      unawaited(_persist(
        'focusHint',
        'تعذّر حفظ إعداد التركيز',
        ReaderPreferences.setFocusHintSeen,
      ));
      _focusHintTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showFocusHint = false);
      });
    }
    _focusPillTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _focusControlsVisible = false);
    });
  }

  Widget _animatedChrome({required Widget child}) =>
      AnimatedChrome(hidden: _focusMode, child: child);

  Widget _focusEdgeStrip({required bool exits}) => FocusEdgeStrip(
        exits: exits,
        onDragStart: (_) => _focusDragDistance = 0,
        onDragUpdate: (dy) => _focusDragDistance += dy,
        onDragEnd: (stripExits) {
          if (stripExits && _focusDragDistance > 40) {
            _setFocusMode(false);
          } else if (!stripExits && _focusDragDistance < -40) {
            _setFocusMode(true);
          }
          _focusDragDistance = 0;
        },
      );

  Widget _focusExitPill() => FocusExitPill(
        showHint: _showFocusHint,
        topPadding: MediaQuery.of(context).padding.top,
        onTap: () => _setFocusMode(false),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PageView.builder(
          controller: _pageController,
      onPageChanged: (index) {
        unawaited(_persist(
          'page',
          'تعذّر حفظ آخر صفحة',
          () => ReaderPreferences.setLastOpenedPage(index + 1),
        ));
        final page = index + 1;
        _prefetchNeighbors(page);
        if (_highlightAyahPage != null && _highlightAyahPage != page) {
          _clearAyahHighlight();
        }
      },
      reverse: true, // For RTL navigation
      itemCount: totalPagesNumber,
      itemBuilder: (context, index) {
        // KFQC vector SVGs are transparent, so a soft blue page tint shows
        // through; asbahani WebP images already carry their own white
        // background.
        final pageBackground =
            _style.isVector ? const Color(0xFFDCEAF7) : Colors.white;
        return Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            color: pageBackground,
          ),
          child: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    _animatedChrome(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _headerRow(index),
                          // Keeps the page artwork's top decoration clear of the header.
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _showMenu(context),
                        behavior: HitTestBehavior.opaque,
                        child: QuranPageImage(
                          page: index + 1,
                          style: _style,
                          highlight: _highlightFor(index + 1),
                          onAyahLongPress: (position, size) =>
                              _handleAyahLongPress(index + 1, position, size),
                        ),
                      ),
                    ),
                    _animatedChrome(child: _footerRow(index)),
                  ],
                ),
              ),
              if (!_focusMode) _focusEdgeStrip(exits: false),
              if (_focusMode) ...[
                _focusEdgeStrip(exits: true),
                if (_focusControlsVisible) _focusExitPill(),
              ],
            ],
          ),
        );
      },
        ),
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: PagePrefetchOverlay(controller: _pagePrefetch),
        ),
        if (_loadError != null)
          ReaderErrorOverlay(
            message: _loadError!,
            retrying: _retrying,
            onRetry: _retryBootstrap,
          ),
      ],
    );
  }

  void _showMenu(
    context, {
    int? initialTabIndex,
    QuranMenuSection initialMenuSection = QuranMenuSection.all,
  }) async {
    var tabIndex = initialTabIndex ?? 0;
    if (initialTabIndex == null) {
      try {
        tabIndex = await ReaderPreferences.lastTabPanelIndex();
      } catch (_) {
        _showMessage('تعذّر تحميل التبويب الأخير');
      }
    }
    // The old juzz/hizb tab (index 4) was merged into the surah tab.
    if (tabIndex >= 4) {
      tabIndex = 0;
    } else {
      tabIndex = tabIndex.clamp(0, 3).toInt();
    }

    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: DefaultTabController(
            length: 4,
            initialIndex: tabIndex,
            child: Builder(
              builder: (context) {
                final tabController = DefaultTabController.of(context);

                tabController.addListener(() {
                  if (!tabController.indexIsChanging) {
                    unawaited(_persist(
                      'tab',
                      'تعذّر حفظ التبويب',
                      () => ReaderPreferences.setLastTabPanelIndex(
                          tabController.index),
                    ));
                  }
                });

                return Column(
                  children: [
                    const TabBar(
                      labelColor: Colors.black,
                      indicatorColor: Colors.blue,
                      tabs: [
                        Tab(icon: Icon(Icons.menu_book)),
                        Tab(icon: Icon(Icons.search)),
                        Tab(icon: Icon(Icons.bookmark)),
                        Tab(icon: Icon(Icons.book)),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          QuranMenuTab(
                            pageController: _pageController,
                            chapters: chapters,
                            initialSection: initialMenuSection,
                            onEntrySelected: _jumpToMenuEntry,
                          ),
                          SearchTab(
                            controller: searchController,
                            search: (query) =>
                                _ayahSearchIndex?.search(query) ??
                                const <dynamic>[],
                            onResultSelected: (ayah) {
                              if (!_pageController.hasClients) return false;
                              unawaited(_openAyah(
                                ayah['page'] as int,
                                ayah['sura_no'] as int,
                                ayah['aya_no'] as int,
                              ));
                              return true;
                            },
                            onToggleBookmark: _toggleBookmarkFromResult,
                            onCopyAyah: _copyAyah,
                            onShareAyah: _shareAyah,
                            bookmarkedAyahs: ayahBookmarks.toSet(),
                          ),
                          BookmarksTab(
                            version: _bookmarksVersion,
                            pages: bookmarks,
                            ayahs: ayahBookmarks,
                            onExport: _exportBookmarks,
                            onImport: _importBookmarks,
                            onPageSelected: _gotoPage,
                            onAyahSelected: (page, surah, ayah) =>
                                _jumpToAyah(page, surah, ayah),
                            pageOfAyah: _pageOfAyah,
                            chapterName: _chapterName,
                            textOfAyah: _textOfAyah,
                            onCopyAyah: _copyAyah,
                            onShareAyah: _shareAyah,
                            onRemoveAyah: _removeAyahBookmark,
                          ),
                          WaysTab(
                            ways: ways,
                            activeIndex: activeWayIndex,
                            keepAwake: _keepAwake,
                            onKeepAwakeChanged: _setKeepAwake,
                            onWaySelected: (index) =>
                                _saveActiveWayIndex(index),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.black12)),
                      ),
                      child: const Text(
                        'وقف لله تعالى',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.black45,
                          fontFamily: 'amiri',
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _jumpToAyah(int page, int surah, int ayah) async {
    final key = '$surah:$ayah';
    if (!ayahBookmarks.contains(key)) return;
    await _openAyah(page, surah, ayah);
  }

  void _showQuickGoToPageDialog(BuildContext context) {
    final quickController = TextEditingController();
    final currentPage = (_pageController.hasClients && _pageController.page != null)
        ? _pageController.page!.toInt() + 1
        : 1;
    quickController.text = currentPage.toString();
    quickController.selection = TextSelection(baseOffset: 0, extentOffset: quickController.text.length);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('انتقل إلى صفحة', textAlign: TextAlign.center),
        content: TextField(
          controller: quickController,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            final pageNumber = int.tryParse(value.trim());
            if (pageNumber != null && pageNumber >= 1 && pageNumber <= totalPagesNumber) {
              Navigator.pop(context);
              Future.delayed(const Duration(milliseconds: 300), () {
                if (_pageController.hasClients) {
                  _pageController.jumpToPage(pageNumber - 1);
                }
              });
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              final pageNumber = int.tryParse(quickController.text.trim());
              if (pageNumber != null && pageNumber >= 1 && pageNumber <= totalPagesNumber) {
                Navigator.pop(context);
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (_pageController.hasClients) {
                    _pageController.jumpToPage(pageNumber - 1);
                  }
                });
              }
            },
            child: const Text('انتقل'),
          ),
        ],
      ),
    );
  }
}
