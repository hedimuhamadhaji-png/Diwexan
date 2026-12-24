import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:diwexan/main.dart';
void main() {
  testWidgets('lobby shows Diwexan', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const DiwexanApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('دیوەخان'), findsWidgets);
    expect(find.textContaining('دۆمینە'), findsWidgets);
  });
  testWidgets('lobby no overflow at phone width', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DiwexanApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.textContaining('هەموو مافەکان'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
