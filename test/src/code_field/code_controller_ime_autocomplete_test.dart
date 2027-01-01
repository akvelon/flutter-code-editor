import 'package:flutter/services.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../common/create_app.dart';

const _header = 'zzexample();\n';

Future<CodeController> _start(WidgetTester wt, {String suffix = ''}) async {
  final controller = await pumpController(wt, '$_header$suffix');
  await wt.pump();
  controller.selection = const TextSelection.collapsed(offset: _header.length);
  await wt.pump();
  return controller;
}

TextEditingValue _edit(
  String prefix, {
  String composing = '',
  String suffix = '',
}) {
  final start = _header.length + prefix.length;
  final end = start + composing.length;
  return TextEditingValue(
    text: '$_header$prefix$composing$suffix',
    selection: TextSelection.collapsed(offset: end),
    composing:
        composing.isEmpty ? TextRange.empty : TextRange(start: start, end: end),
  );
}

void main() {
  for (final prefix in ['zz', 'qq']) {
    final hasSuggestion = prefix == 'zz';
    for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.tab]) {
      testWidgets(
        '${key.keyLabel} after committing 你 with prefix "$prefix"',
        (wt) async {
          final controller = await _start(wt);

          wt.testTextInput.updateEditingValue(_edit(prefix));
          await wt.pump();
          expect(controller.popupController.shouldShow, hasSuggestion);

          final marked = _edit(prefix, composing: 'ni');
          wt.testTextInput.updateEditingValue(marked);
          await wt.pump();
          expect(controller.value, marked);
          expect(controller.popupController.shouldShow, isFalse);

          final commit = _edit('$prefix你');
          wt.testTextInput.updateEditingValue(commit);
          await wt.pump();
          expect(controller.value, commit);
          expect(controller.popupController.shouldShow, isFalse);

          await wt.sendKeyEvent(key);
          await wt.pump();
          final inserted = key == LogicalKeyboardKey.enter ? '\n' : '  ';
          expect(controller.fullText, '${commit.text}$inserted');
        },
      );
    }
  }

  for (final suffix in [';\nkeep();', '']) {
    final location = suffix.isEmpty ? 'at EOF' : 'before another line';
    testWidgets('Tab completes the committed prefix $location', (wt) async {
      final controller = await _start(wt, suffix: suffix);
      controller.autocompleter.setCustomWords(['zzapple']);

      wt.testTextInput.updateEditingValue(_edit('zz', suffix: suffix));
      await wt.pump();
      expect(controller.popupController.suggestions, ['zzapple', 'zzexample']);

      final marked = _edit('zz', composing: 'ex', suffix: suffix);
      wt.testTextInput.updateEditingValue(marked);
      await wt.pump();
      expect(controller.popupController.shouldShow, isFalse);

      wt.testTextInput
          .updateEditingValue(marked.copyWith(composing: TextRange.empty));
      await wt.pump();
      expect(controller.popupController.shouldShow, isTrue);
      expect(controller.popupController.suggestions, ['zzexample']);

      await wt.sendKeyEvent(LogicalKeyboardKey.tab);
      await wt.pump();
      final tail = suffix.isEmpty ? ' ' : suffix;
      expect(controller.fullText, '${_header}zzexample$tail');
    });
  }

  testWidgets('Pending suggestions cannot reopen the popup during composition',
      (wt) async {
    final controller = await _start(wt);
    // Start composing before the lookup for "zz" has completed.
    controller.value = _edit('zz');
    controller.value = _edit('zz', composing: 'ni');
    await wt.pump();
    expect(controller.popupController.shouldShow, isFalse);
  });

  testWidgets('Undo dismisses suggestions for the committed word', (wt) async {
    final controller = await _start(wt);
    controller.value = _edit('', composing: 'zz');
    controller.value = _edit('zz');
    await wt.pump();
    expect(controller.popupController.shouldShow, isTrue);

    controller.historyController.undo();
    await wt.pump();
    expect(controller.fullText, _header);
    expect(controller.popupController.shouldShow, isFalse);

    await wt.sendKeyEvent(LogicalKeyboardKey.enter);
    await wt.pump();
    expect(controller.fullText, '$_header\n');
  });
}
