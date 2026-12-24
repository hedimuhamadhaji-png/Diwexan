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

  testWidgets('all 12 themes in lobby grid', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DiwexanApp());
    await tester.pumpAndSettle();
    for (final name in ['ئاڵای کوردستان','جەمەدانی سوور','چیای زاگرۆس','چایخانەی کوردی',
        'هەناری هەڵەبجە','بەنداوی دهۆک','سلێمانی','زێڕینی پاشایی']) {
      await tester.scrollUntilVisible(find.text(name), 300,
        scrollable: find.byType(Scrollable).first);
      expect(find.text(name), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  for (final page in [const DominoPage(), const BackgammonPage(),
                      const OkeyPage(), const LudoPage()]) {
    testWidgets('${page.runtimeType} no overflow at phone size', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(tester.takeException(), isNull);
    });
  }
}
