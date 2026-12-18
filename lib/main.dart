// Reproduces "Null check operator used on a null value" in
// RenderEditableContainerBox.childAtPosition (fleather 1.28.0), reached from
// the editor's scroll listener when a scroll notification arrives after a
// line was added to a block and before the editor rebuilt.
//
// See README.md for the steps.
import 'package:fleather/fleather.dart';
import 'package:flutter/foundation.dart';
// fleather 1.28 is built on the decoupled material_ui package, so the app is too.
import 'package:material_ui/material_ui.dart';

/// The last error Flutter reported, shown in the red banner.
final lastError = ValueNotifier<String?>(null);

void main() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    lastError.value =
        '${details.exceptionAsString()}\n${_frames(details.stack)}';
    previous?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    lastError.value = '$error\n${_frames(stack)}';
    return false;
  };
  runApp(const ReproApp());
}

String _frames(StackTrace? stack) => (stack?.toString() ?? '')
    .split('\n')
    .where((l) => l.contains('fleather'))
    .take(4)
    .join('\n');

ParchmentDocument buildDocument() {
  final delta = Delta();
  for (var i = 1; i <= 60; i++) {
    delta
      ..insert('Item $i')
      ..insert('\n', {'block': 'ul'});
  }
  return ParchmentDocument.fromDelta(delta);
}

class ReproApp extends StatelessWidget {
  const ReproApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'fleather scroll repro',
    home: const ReproPage(),
    debugShowCheckedModeBanner: false,
  );
}

class ReproPage extends StatefulWidget {
  const ReproPage({super.key});

  @override
  State<ReproPage> createState() => ReproPageState();
}

class ReproPageState extends State<ReproPage> {
  final controller = FleatherController(document: buildDocument());
  final scrollController = ScrollController();
  final focusNode = FocusNode();

  /// Adds a line to the list block at the selection, then scrolls before the
  /// next frame. This is what happens in an app when the user presses Return
  /// while a fling is still running, or when the editor scrolls to bring the
  /// caret into view: the scroll listener runs while the block's render
  /// children do not include the new line yet.
  void insertLineThenScroll() {
    final selection = controller.selection;
    if (!selection.isValid) return;
    final at = selection.start;
    controller.replaceText(
      at,
      0,
      '\n',
      selection: TextSelection(baseOffset: at + 1, extentOffset: at + 5),
    );
    scrollController.jumpTo(scrollController.offset + 10);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('fleather scroll repro')),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '1. Double-tap a word in the list so the selection handles show.\n'
                '2. Press "Insert line, then scroll".',
              ),
            ),
            ValueListenableBuilder<String?>(
              valueListenable: lastError,
              builder: (context, error, _) => Container(
                key: const Key('status'),
                width: double.infinity,
                color: error == null
                    ? Colors.green.shade100
                    : Colors.red.shade100,
                padding: const EdgeInsets.all(12),
                child: Text(
                  error == null ? 'No error reported.' : 'ERROR\n$error',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            Expanded(
              child: FleatherEditor(
                controller: controller,
                scrollController: scrollController,
                focusNode: focusNode,
                padding: const EdgeInsets.all(12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              // The button must not take focus from the editor: the selection
              // overlay has to be showing when the scroll arrives.
              child: Focus(
                canRequestFocus: false,
                descendantsAreFocusable: false,
                child: FilledButton(
                  key: const Key('repro'),
                  onPressed: insertLineThenScroll,
                  child: const Text('Insert line, then scroll'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
