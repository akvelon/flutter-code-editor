import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../common/create_app.dart';

void main() {
  test('Composing-only updates are applied', () {
    final controller = createController('');
    controller.value = const TextEditingValue(
      text: 'ni',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 1),
    );

    controller.value = const TextEditingValue(
      text: 'ni',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 2),
    );

    expect(controller.value.composing, const TextRange(start: 0, end: 2));
    controller.dispose();
  });

  test('Composing text is committed correctly after IME selection', () {
    final controller = createController('}');
    controller.selection = const TextSelection.collapsed(offset: 1);

    controller.value = const TextEditingValue(
      text: '} ni',
      selection: TextSelection.collapsed(offset: 4),
      composing: TextRange(start: 2, end: 4),
    );

    controller.value = const TextEditingValue(
      text: '} 你',
      selection: TextSelection.collapsed(offset: 3),
    );

    expect(controller.text, '} 你');
    expect(controller.fullText, '} 你');
    controller.dispose();
  });

  const block = 'void f() {\n  keep();\n}\n';
  const folded = 'void f() {\n';
  const source = '${block}word';
  const visible = '${folded}word';
  const newline = folded.length - 1;
  const acrossFold = TextRange(start: newline, end: visible.length);

  for (final key in [LogicalKeyboardKey.backspace, LogicalKeyboardKey.delete]) {
    final backspace = key == LogicalKeyboardKey.backspace;
    final caret = backspace ? folded.length : newline;
    final compositions = {
      'no composition': TextRange.empty,
      'adjacent composition': backspace
          ? TextRange(start: caret, end: visible.length)
          : TextRange(start: caret - 1, end: caret),
      'composition including the newline': acrossFold,
    };

    for (final entry in compositions.entries) {
      for (final platformEdit in [false, true]) {
        final via = platformEdit ? 'platform update' : 'key event';
        testWidgets(
          '${key.keyLabel} at a fold via $via, ${entry.key}',
          (wt) async {
            final controller = await pumpController(wt, source);
            controller.foldAt(0);
            await wt.pump();
            final before = TextEditingValue(
              text: visible,
              selection: TextSelection.collapsed(offset: caret),
              composing: entry.value,
            );
            wt.testTextInput.updateEditingValue(before);
            await wt.pump();
            expect(controller.value, before);
            final folds = controller.code.foldedBlocks;
            expect(folds, hasLength(1));

            if (platformEdit) {
              wt.testTextInput.updateEditingValue(
                TextEditingValue(
                  text: before.text.replaceRange(newline, newline + 1, ''),
                  selection: const TextSelection.collapsed(offset: newline),
                ),
              );
            } else {
              await wt.sendKeyEvent(key);
            }
            await wt.pump();

            expect(controller.fullText, source);
            expect(controller.text, before.text);
            expect(controller.code.foldedBlocks, folds);
          },
        );
      }
    }
  }

  for (final atEnd in [false, true]) {
    final side = atEnd ? 'after' : 'before';
    test('Commit a word marked across a fold with the caret $side it', () {
      final controller = createController(source);
      addTearDown(controller.dispose);
      controller.foldAt(0);
      controller.value = controller.value.copyWith(
        selection: TextSelection.collapsed(
          offset: atEnd ? visible.length : folded.length,
        ),
        composing: acrossFold,
      );
      controller.value = TextEditingValue(
        text: '$folded你',
        selection: TextSelection.collapsed(
          offset: atEnd ? folded.length + 1 : folded.length,
        ),
      );

      expect(controller.fullText, '$block你');
      expect(controller.code.foldedBlocks, hasLength(1));
      controller.historyController.undo();
      expect(controller.fullText, source);
      controller.historyController.redo();
      expect(controller.fullText, '$block你');
      expect(controller.code.foldedBlocks, hasLength(1));
    });
  }

  test('Backspace before marked text removes a blank line below a fold', () {
    final controller = createController('$block\nword');
    addTearDown(controller.dispose);
    controller.foldAt(0);
    final start = controller.text.indexOf('word');
    controller.value = controller.value.copyWith(
      selection: TextSelection.collapsed(offset: start),
      composing: TextRange(start: start, end: start + 4),
    );
    controller.value = TextEditingValue(
      text: visible,
      selection: TextSelection.collapsed(offset: start - 1),
    );

    expect(controller.fullText, source);
    expect(controller.code.foldedBlocks, hasLength(1));
  });

  const selections = {
    'caret': TextSelection.collapsed(offset: folded.length),
    'word selected': TextSelection(
      baseOffset: folded.length,
      extentOffset: visible.length,
    ),
    'newline and word selected': TextSelection(
      baseOffset: newline,
      extentOffset: visible.length,
    ),
  };
  for (final entry in selections.entries) {
    test('Replacing a marked newline and word, ${entry.key}', () {
      final controller = createController(source);
      addTearDown(controller.dispose);
      controller.foldAt(0);
      controller.value = controller.value.copyWith(
        selection: entry.value,
        composing: acrossFold,
      );
      const commit = TextEditingValue(
        text: 'void f() {你',
        selection: TextSelection.collapsed(offset: newline + 1),
      );
      controller.value = commit;

      final foldSelected = entry.value.start == newline;
      expect(controller.fullText, foldSelected ? commit.text : source);
      expect(controller.code.foldedBlocks, hasLength(foldSelected ? 0 : 1));
    });
  }
}
