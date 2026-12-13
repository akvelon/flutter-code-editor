import 'package:equatable/equatable.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Public editor models compare by value in an Equatable set', () {
    List<Equatable> modelsAt(int line) => [
          FoldableBlock(
            firstLine: line,
            lastLine: line,
            type: FoldableBlockType.braces,
          ),
          InvalidFoldableBlock(startLine: line, type: FoldableBlockType.braces),
          NamedSection(firstLine: line, lastLine: line, name: 'section'),
        ];

    final models = modelsAt(1).toSet();

    expect(models.containsAll(modelsAt(1)), isTrue);
    expect(models.intersection(modelsAt(2).toSet()), isEmpty);
  });
}
