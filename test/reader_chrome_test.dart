import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:asbahani/widgets/reader_chrome.dart';

Widget _overlayApp({
  required bool retrying,
  required VoidCallback onRetry,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Stack(
        children: [
          const SizedBox.expand(),
          ReaderErrorOverlay(
            message: 'تعذّر تحميل بيانات المصحف',
            retrying: retrying,
            onRetry: onRetry,
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('ReaderErrorOverlay exposes a retry action', (tester) async {
    var retries = 0;
    await tester.pumpWidget(_overlayApp(
      retrying: false,
      onRetry: () => retries++,
    ));

    expect(find.text('تعذّر تحميل بيانات المصحف'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    expect(retries, 1);
  });

  testWidgets('ReaderErrorOverlay disables retry while retrying', (tester) async {
    await tester.pumpWidget(_overlayApp(
      retrying: true,
      onRetry: () => fail('retry must stay disabled'),
    ));

    expect(find.text('جارٍ المحاولة...'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsNothing);
  });
}
