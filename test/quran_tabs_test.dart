import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:asbahani/screens/quran_tabs.dart';

/// The real tabs call Navigator.pop before reporting a selection, so exercise
/// them on a pushed route rather than at the root of the app.
Future<void> pumpTabInRoute(WidgetTester tester, Widget tab) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => Scaffold(body: tab)),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('WaysTab reports the selected style and wake setting',
      (tester) async {
    int? selected;
    bool? wakeChanged;
    await pumpTabInRoute(
      tester,
      WaysTab(
        ways: const ['أول', 'ثانٍ'],
        activeIndex: 0,
        keepAwake: false,
        onKeepAwakeChanged: (value) => wakeChanged = value,
        onWaySelected: (index) => selected = index,
      ),
    );

    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);

    final switchTile = tester.widget<SwitchListTile>(find.byType(SwitchListTile));
    expect(switchTile.value, isFalse);
    switchTile.onChanged!(true);
    expect(wakeChanged, isTrue);

    await tester.tap(find.text('ثانٍ'));
    await tester.pumpAndSettle();
    expect(selected, 1);
    expect(find.text('open'), findsOneWidget); // route was popped
  });

  testWidgets('BookmarksTab exports, imports and jumps to saved entries',
      (tester) async {
    final version = ValueNotifier<int>(0);
    addTearDown(version.dispose);
    int? pageSelected;
    List<int>? ayahSelected;
    var exports = 0;
    var imports = 0;
    var copies = 0;
    var shares = 0;
    var removed = false;

    await pumpTabInRoute(
      tester,
      BookmarksTab(
        version: version,
        pages: const [7],
        ayahs: const ['2:255'],
        onExport: () => exports++,
        onImport: () => imports++,
        onPageSelected: (page) => pageSelected = page,
        onAyahSelected: (page, surah, ayah) =>
            ayahSelected = [page, surah, ayah],
        pageOfAyah: (surah, ayah) =>
            surah == 2 && ayah == 255 ? 42 : null,
        chapterName: (surah) => 'البقرة',
        textOfAyah: (surah, ayah) => 'نص الآية',
        onCopyAyah: (surah, ayah) => copies++,
        onShareAyah: (surah, ayah) => shares++,
        onRemoveAyah: (surah, ayah) => removed = true,
      ),
    );

    expect(find.text('الصفحة 7'), findsOneWidget);
    expect(find.text('الآية 255 - البقرة'), findsOneWidget);
    expect(find.text('صفحة 42 • نص الآية'), findsOneWidget);

    await tester.tap(find.text('تصدير'));
    await tester.tap(find.text('استيراد'));
    expect(exports, 1);
    expect(imports, 1);

    await tester.tap(find.byTooltip('إجراءات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخ الآية'));
    await tester.pumpAndSettle();
    expect(copies, 1);

    await tester.tap(find.byTooltip('إجراءات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مشاركة الآية'));
    await tester.pumpAndSettle();
    expect(shares, 1);

    await tester.tap(find.byTooltip('إجراءات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إزالة الحفظ'));
    await tester.pumpAndSettle();
    expect(find.text('إزالة الآية من المحفوظات؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'إزالة'));
    await tester.pumpAndSettle();
    expect(removed, isTrue);

    await tester.tap(find.text('الصفحة 7'));
    await tester.pumpAndSettle();
    expect(pageSelected, 7);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الآية 255 - البقرة'));
    await tester.pumpAndSettle();
    expect(ayahSelected, [42, 2, 255]);
  });

  testWidgets('BookmarksTab rebuilds when the parent bumps the version',
      (tester) async {
    final version = ValueNotifier<int>(0);
    addTearDown(version.dispose);
    final pages = <int>[7];

    await pumpTabInRoute(
      tester,
      BookmarksTab(
        version: version,
        pages: pages,
        ayahs: const <String>[],
        onExport: () {},
        onImport: () {},
        onPageSelected: (_) {},
        onAyahSelected: (_, __, ___) {},
        pageOfAyah: (_, __) => null,
        chapterName: (_) => '',
        textOfAyah: (_, __) => '',
        onCopyAyah: (_, __) {},
        onShareAyah: (_, __) {},
        onRemoveAyah: (_, __) {},
      ),
    );

    expect(find.text('الصفحة 9'), findsNothing);
    pages.add(9);
    version.value++;
    await tester.pumpAndSettle();
    expect(find.text('الصفحة 9'), findsOneWidget);
  });

  testWidgets('SearchTab debounces, reports queries and the selected ayah',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? query;
    dynamic selected;
    final results = [
      {
        'aya_text_emlaey': 'نص الآية',
        'sura_name_ar': 'البقرة',
        'page': 3,
        'sura_no': 2,
        'aya_no': 255,
      },
    ];

    await pumpTabInRoute(
      tester,
      SearchTab(
        controller: controller,
        search: (value) {
          query = value;
          return results;
        },
        onResultSelected: (ayah) {
          selected = ayah;
          return true;
        },
        onToggleBookmark: (_) => true,
        onCopyAyah: (_, __) {},
        onShareAyah: (_, __) {},
        bookmarkedAyahs: const <String>{},
      ),
    );

    await tester.enterText(find.byType(TextField), 'بقره');
    expect(query, isNull); // still inside the debounce window
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(query, 'بقره');
    expect(find.text('1 نتيجة'), findsOneWidget);
    expect(find.textContaining('البقرة / ص'), findsOneWidget);

    await tester.tap(find.textContaining('البقرة / ص'));
    await tester.pumpAndSettle();
    expect(selected, isNotNull);
    expect(find.text('open'), findsOneWidget); // result popped the route
  });
}
