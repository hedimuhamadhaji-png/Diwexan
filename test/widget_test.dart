import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diwexan/main.dart';

void main() {
  resolveSiteUrlTests();
  allowlistTests();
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
  const base =
      'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';
  test('QR https invite is used exactly, code and fragment kept', () {
    const link = '$base?code=AB12#invite=DWX-AB12';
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

void allowlistTests() {
  const base =
      'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';
  test('exact site link allowed, lookalikes rejected', () {
    expect(isAllowedSiteUrl(base), isTrue);
    expect(isAllowedSiteUrl('$base?code=AB12#invite=DWX-1'), isTrue);
    expect(isAllowedSiteUrl('https://muse.ai/s/other-space/token'), isFalse);
    expect(isAllowedSiteUrl('https://evil.muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew'), isFalse);
    expect(isAllowedSiteUrl('http://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew'), isFalse);
    expect(isAllowedSiteUrl('https://muse.ai@evil.example/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew'), isFalse);
    expect(isAllowedSiteUrl('javascript:alert(1)'), isFalse);
    expect(isAllowedSiteUrl('data:text/html,hi'), isFalse);
  });
  test('tampered base/config/deep link cannot move the app', () {
    expect(resolveSiteUrl(baseUrl: 'https://evil.example/phish'), base);
    expect(
        resolveSiteUrl(baseUrl: base, deepLink: 'https://muse.ai/login'),
        base);
    expect(
        resolveSiteUrl(baseUrl: base, deepLink: 'https://evil.example/'),
        base);
  });
  test('deep link injects only sanitised invite codes', () {
    final url = resolveSiteUrl(
        baseUrl: base,
        deepLink: 'diwexan://join?code=AB12&admin=1&next=https://evil.example');
    expect(Uri.parse(url).queryParameters, {'code': 'AB12'});
    final bad = resolveSiteUrl(
        baseUrl: base, deepLink: 'diwexan://join?code=<script>');
    expect(Uri.parse(bad).queryParameters.containsKey('code'), isFalse);
  });
  test('external allowlist: share + official releases only', () {
    expect(isAllowedExternalUrl('https://wa.me/?text=hi'), isTrue);
    expect(isAllowedExternalUrl('https://t.me/share/url?url=x'), isTrue);
    expect(
        isAllowedExternalUrl(
            'https://github.com/hedimuhamadhaji-png/Diwexan/releases/latest'),
        isTrue);
    expect(isAllowedExternalUrl('https://github.com/someone-else/evil'), isFalse);
    expect(isAllowedExternalUrl('https://evil.example/'), isFalse);
    expect(isAllowedExternalUrl('intent://scan#Intent;scheme=zxing;end'), isFalse);
    expect(isAllowedExternalUrl('file:///etc/passwd'), isFalse);
    expect(isAllowedExternalUrl('tel:+123'), isFalse);
  });
}
