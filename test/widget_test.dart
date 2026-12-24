import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diwexan/main.dart';

void main() {
  testWidgets('fallback shows Diwexan name and copyright, no native games',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DiwexanApp(loadSite: false));
    await tester.pump();
    expect(find.text('دیوەخان'), findsOneWidget);
    expect(find.textContaining('هێدی حاجی'), findsOneWidget);
    expect(find.textContaining('وەشانی تێست'), findsOneWidget);
    expect(find.text('دووبارە هەوڵ بدەرەوە'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
