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
        keepAwake: false,
        onKeepAwakeChanged: (value) => wakeChanged = value,
        onWaySelected: (index) => selected = index,
      ),
    );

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
      ),
    );

    expect(find.text('الصفحة 7'), findsOneWidget);
    expect(find.text('الآية 255 - البقرة'), findsOneWidget);
    expect(find.text('صفحة 42'), findsOneWidget);

    await tester.tap(find.text('تصدير'));
    await tester.tap(find.text('استيراد'));
    expect(exports, 1);
    expect(imports, 1);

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
      ),
    );

    expect(find.text('الصفحة 9'), findsNothing);
    pages.add(9);
    version.value++;
    await tester.pumpAndSettle();
    expect(find.text('الصفحة 9'), findsOneWidget);
  });

  testWidgets('SearchTab reports queries and the selected ayah',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? query;
    dynamic selected;

    await pumpTabInRoute(
      tester,
      SearchTab(
        controller: controller,
        results: const [
          {
            'aya_text_emlaey': 'نص الآية',
            'sura_name_ar': 'البقرة',
            'page': 3,
            'sura_no': 2,
            'aya_no': 255,
          },
        ],
        onQueryChanged: (value) => query = value,
        onResultSelected: (ayah) {
          selected = ayah;
          return true;
        },
      ),
    );

    await tester.enterText(find.byType(TextField), 'بقره');
    expect(query, 'بقره');
    expect(find.textContaining('البقرة / ص'), findsOneWidget);

    await tester.tap(find.textContaining('البقرة / ص'));
    await tester.pumpAndSettle();
    expect(selected, isNotNull);
    expect(find.text('open'), findsOneWidget); // result popped the route
  });
}
