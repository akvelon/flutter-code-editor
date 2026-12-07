import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../common/create_app.dart';
import '../common/snippets.dart';

void main() {
  test('Composing after a folded read-only section preserves its contents', () {
    final controller = createController(MethodSnippet.full);
    addTearDown(controller.dispose);
    controller.readOnlySectionNames = {'section1'};
    controller.foldAt(1);
    expect(controller.text, MethodSnippet.visibleFolded1);
    final foldedBlocks = controller.code.foldedBlocks;
    expect(foldedBlocks, hasLength(1));

    controller.selection =
        TextSelection.collapsed(offset: controller.text.length);
    final initial = controller.value;

    void expectDocument(String suffix) {
      expect(controller.text, '${MethodSnippet.visibleFolded1}$suffix');
      expect(controller.fullText, '${MethodSnippet.full}$suffix');
      expect(controller.code.foldedBlocks, foldedBlocks);
      expect(
        controller.code.lines.lines.map((line) => line.isReadOnly),
        [false, true, true, false, false],
      );
    }

    for (final preedit in ['n', 'ni', '你']) {
      final update = _imeReplacement(initial, preedit);
      controller.value = update;
      expect(controller.value, update);
      expectDocument(preedit);
    }

    final commit = _imeReplacement(initial, '你', composing: false);
    controller.value = commit;
    expect(controller.value, commit);
    expectDocument('你');

    controller.historyController.undo();
    expectDocument('');
    controller.historyController.redo();
    expectDocument('你');
  });

  group('IME edits touching a named read-only section', () {
    final protectedOffset = MethodSnippet.visible.indexOf('method');
    final selections = {
      'inside the section': TextSelection.collapsed(offset: protectedOffset),
      'across its start': TextSelection(
        baseOffset: MethodSnippet.visible.indexOf('MyClass'),
        extentOffset: protectedOffset,
      ),
    };

    for (final entry in selections.entries) {
      test(entry.key, () {
        final controller = createController(MethodSnippet.full);
        addTearDown(controller.dispose);
        controller.readOnlySectionNames = {'section1'};
        controller.selection = entry.value;
        final initial = controller.value;
        expect(initial.text, MethodSnippet.visible);

        final updates = [
          _imeReplacement(initial, 'n'),
          _imeReplacement(initial, 'ni'),
          // After the text edit is rejected, Chrome can mark the original text.
          initial.copyWith(
            composing:
                TextRange(start: protectedOffset, end: protectedOffset + 2),
          ),
          _imeReplacement(initial, '你', composing: false),
        ];
        for (final update in updates) {
          controller.value = update;
          expect(controller.value, initial);
          expect(controller.fullText, MethodSnippet.full);
          expect(
            controller.code.lines.lines.map((line) => line.isReadOnly),
            [false, true, true, false, false],
          );
        }
      });
    }
  });

  test('A candidate and the preceding keystroke undo separately', () {
    final controller = createController('');
    addTearDown(controller.dispose);
    controller.selection = const TextSelection.collapsed(offset: 0);
    controller.value = const TextEditingValue(
      text: '!',
      selection: TextSelection.collapsed(offset: 1),
    );
    final beforeComposition = controller.value;

    controller.value = _imeReplacement(beforeComposition, 'n');
    controller.value = _imeReplacement(beforeComposition, 'ni');
    final commit = _imeReplacement(beforeComposition, '你', composing: false);
    controller.value = commit;
    expect(controller.value, commit);

    controller.historyController.undo();
    expect(controller.value, beforeComposition);
    controller.historyController.undo();
    expect(controller.text, '');
    controller.historyController.redo();
    expect(controller.value, beforeComposition);
    controller.historyController.redo();
    expect(controller.value, commit);
  });

  test('Canceling composition preserves a pending redo', () {
    final controller = createController('');
    addTearDown(controller.dispose);
    controller.selection = const TextSelection.collapsed(offset: 0);
    const previousEdit = TextEditingValue(
      text: '!',
      selection: TextSelection.collapsed(offset: 1),
    );
    controller.value = previousEdit;
    controller.historyController.undo();
    final initial = controller.value;
    expect(initial.text, '');

    controller.value = _imeReplacement(initial, 'ni');
    controller.value = initial;
    expect(controller.value, initial);
    controller.historyController.redo();
    expect(controller.value, previousEdit);
  });
}

TextEditingValue _imeReplacement(
  TextEditingValue initial,
  String input, {
  bool composing = true,
}) {
  final selection = initial.selection;
  final end = selection.start + input.length;
  return TextEditingValue(
    text: initial.text.replaceRange(selection.start, selection.end, input),
    selection: TextSelection.collapsed(offset: end),
    composing: composing
        ? TextRange(start: selection.start, end: end)
        : TextRange.empty,
  );
}
