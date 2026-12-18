# fleather: null check in the selection overlay when a scroll arrives before the rebuild

Sample app for [fleather-editor/fleather#596](https://github.com/fleather-editor/fleather/pull/596).

| Branch | fleather | Result |
|---|---|---|
| [`main`](../../tree/main) | 1.28.0 from pub.dev | reproduces the error |
| [`fix`](../../tree/fix) | the PR's branch, as a `dependency_overrides` git dependency | no error |

The only difference between the branches is `pubspec.yaml` / `pubspec.lock`
([compare](../../compare/main...fix)).

## The error

Release builds (this is what we see from production, Android and iOS):

```
Null check operator used on a null value
#0 RenderEditableContainerBox.childAtPosition (package:fleather/src/rendering/editable_box.dart:258)
#1 RenderEditableTextBlock.preferredLineHeight (package:fleather/src/rendering/editable_text_block.dart:201)
#2 EditorTextSelectionOverlay._updateSelectionOverlay (package:fleather/src/widgets/text_selection.dart:262)
#3 EditorTextSelectionOverlay.updateForScroll (package:fleather/src/widgets/text_selection.dart:288)
#4 RawEditorState._updateSelectionOverlayForScroll (package:fleather/src/widgets/editor.dart:1379)
```

Debug builds stop one line earlier, on the assertion
`'targetChild != null': No child at position TextPosition(...)`.

## Reproduce with the test (no device needed)

```sh
git checkout main && flutter pub get && flutter test   # fails with the assertion above
git checkout fix  && flutter pub get && flutter test   # passes
```

`test/repro_test.dart` boots the app and does the two steps below.

## Reproduce by hand

```sh
flutter run            # main: error; fix: no error
```

1. Double-tap a word in the bulleted list, so the selection handles and toolbar show.
2. Press **Insert line, then scroll**.

On `main` the green "No error reported." banner turns red and shows the assertion
(debug) or the null check (`flutter run --release`). On `fix` it stays green and the
new line appears.

## What the button does

```dart
controller.replaceText(at, 0, '\n', selection: ...); // a new line in the list block
scrollController.jumpTo(scrollController.offset + 10); // a scroll before the next frame
```

That is the deterministic form of what happens in a real app when a scroll notification
arrives between a document change and the rebuild: the user presses Return while a fling
is still running, or the editor scrolls to bring the caret into view. The scroll listener
(`_updateSelectionOverlayForScroll`) asks the render tree for the line height at the
selection, but the block's render children do not include the new line until the next
frame, so `childAtPosition` finds no child.

## Environment

Flutter 3.47.5, fleather 1.28.0. The app imports `package:material_ui` because fleather
1.28 is built on it.
