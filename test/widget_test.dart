import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diwexan/main.dart';

void main() {
  resolveSiteUrlTests();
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

void resolveSiteUrlTests() {
  const base = 'https://muse.ai/s/diwexan-x/token';
  test('QR https invite is used exactly, code and fragment kept', () {
    const link = 'https://muse.ai/s/diwexan-x/token?code=AB12#seat';
    expect(resolveSiteUrl(baseUrl: base, deepLink: link), link);
  });
  test('diwexan://join?code= keeps code, no join=join pollution', () {
    final url = resolveSiteUrl(baseUrl: base, deepLink: 'diwexan://join?code=AB12');
    expect(Uri.parse(url).queryParameters, {'code': 'AB12'});
  });
  test('diwexan://join/AB12 becomes code=AB12', () {
    final url = resolveSiteUrl(baseUrl: base, deepLink: 'diwexan://join/AB12');
    expect(Uri.parse(url).queryParameters['code'], 'AB12');
  });
  test('no deep link returns cached/base URL unchanged', () {
    expect(resolveSiteUrl(baseUrl: base), base);
    expect(resolveSiteUrl(baseUrl: base, deepLink: ''), base);
  });
}
