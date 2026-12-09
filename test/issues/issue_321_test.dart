import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highlight/languages/dart.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'Issue 321: CodeField builds inside an app built on material_ui',
    (WidgetTester wt) async {
      final controller = CodeController(
        text: 'void main() {\n  print(1);\n}\n',
        language: dart,
      );
      addTearDown(controller.dispose);

      await wt.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CodeTheme(
              data: CodeThemeData(),
              child: CodeField(controller: controller),
            ),
          ),
        ),
      );

      expect(wt.takeException(), isNull);
      // The editor's text field resolves the material_ui ancestors instead of
      // looking for the in-SDK Material types.
      expect(find.byType(TextField), findsOneWidget);

      await wt.tap(find.byType(TextField));
      await wt.enterText(find.byType(TextField), 'x');
      await wt.pump();
      expect(wt.takeException(), isNull);
      expect(controller.fullText, 'x');
    },
  );
}
