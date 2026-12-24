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
}
