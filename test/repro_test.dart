// Runs the two steps from the README against the real app.
//   main branch (fleather 1.28.0 from pub.dev): FAILS with the assertion
//     "No child at position TextPosition(...)" (the null check in release).
//   fix branch (fleather PR #596): passes.
import 'package:fleather_scroll_repro/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'inserting a line and scrolling before the rebuild does not throw',
    (tester) async {
      await tester.pumpWidget(const ReproApp());

      // 1. Double-tap a word so the selection overlay is showing.
      final word =
          tester.getTopLeft(find.text('Item 3', findRichText: true).first) +
          const Offset(10, 5);
      await tester.tapAt(word);
      await tester.tapAt(word);
      await tester.pumpAndSettle();
      expect(find.byType(TextSelectionToolbar), findsOneWidget);

      // 2. Press the button: a new line, then a scroll, in the same frame.
      await tester.tap(find.byKey(const Key('repro')));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('No error reported.'), findsOneWidget);

      // Let the history throttle timer started by the edit fire.
      await tester.pump(const Duration(seconds: 1));
    },
  );
}
