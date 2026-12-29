import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:diwexan/main.dart';

void main() {
  resolveSiteUrlTests();
  allowlistTests();
  errorHandlingTests();
  staleCallbackTests();
  testWidgets('fallback shows Diwexan name and copyright, no native games', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const DiwexanApp(loadSite: false));
    await tester.pump();
    expect(find.text('دیوەخان'), findsOneWidget);
    expect(find.textContaining('هێدی حاجی'), findsOneWidget);
    expect(find.textContaining('وەشانی تاقیکاری'), findsOneWidget);
    expect(find.text('دووبارە هەوڵ بدە'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('fallback does not overflow on a small screen at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const DiwexanApp(loadSite: false));
    await tester.pump();
    expect(find.text('دیوەخان'), findsOneWidget);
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
    final url = resolveSiteUrl(
      baseUrl: base,
      deepLink: 'diwexan://join?code=AB12',
    );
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
  // Regression (Devin round 6): Uri.replace(queryParameters: null,
  // fragment: null) KEEPS the original query/fragment, so arbitrary
  // ?foo=bar#section used to survive sanitising whenever no invite
  // parameter/fragment replaced it. Sanitised URLs are now rebuilt
  // from scheme/host/path only.
  test('arbitrary query/fragment removed, with and without invite', () {
    // No invite at all: query and fragment both go, exactly.
    expect(resolveSiteUrl(baseUrl: '$base?foo=bar#section'), base);
    expect(resolveSiteUrl(baseUrl: '$base?foo=bar'), base);
    expect(resolveSiteUrl(baseUrl: '$base#section'), base);
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: '$base?foo=bar#section'),
      base,
    );
    // Invite query kept, arbitrary query + fragment removed.
    expect(
      resolveSiteUrl(baseUrl: '$base?foo=bar&code=AB12#section'),
      '$base?code=AB12',
    );
    expect(
      resolveSiteUrl(
        baseUrl: base,
        deepLink: '$base?foo=bar&join=CD34#section',
      ),
      '$base?join=CD34',
    );
    // Invite fragment kept, arbitrary query removed.
    expect(
      resolveSiteUrl(baseUrl: '$base?foo=bar#invite=AB12'),
      '$base#invite=AB12',
    );
    // Both invite parts kept, everything else removed.
    expect(
      resolveSiteUrl(
        baseUrl: base,
        deepLink: '$base?code=AB12&foo=bar#invite=AB12',
      ),
      '$base?code=AB12#invite=AB12',
    );
    // diwexan:// deep link: junk fragment must not inherit the base
    // invite fragment, and junk query must not ride along.
    expect(
      resolveSiteUrl(
        baseUrl: '$base?code=OLD1#invite=OLD1',
        deepLink: 'diwexan://join?code=NEW2&foo=bar#section',
      ),
      '$base?code=NEW2',
    );
    expect(
      resolveSiteUrl(
        baseUrl: '$base?foo=bar#section',
        deepLink: 'diwexan://join/AB12',
      ),
      '$base?code=AB12',
    );
  });
}

void allowlistTests() {
  const base =
      'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';
  test('exact site link allowed, lookalikes rejected', () {
    expect(isAllowedSiteUrl(base), isTrue);
    expect(isAllowedSiteUrl('$base?code=AB12#invite=DWX-1'), isTrue);
    expect(isAllowedSiteUrl('https://muse.ai/s/other-space/token'), isFalse);
    expect(
      isAllowedSiteUrl(
        'https://evil.muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew',
      ),
      isFalse,
    );
    expect(
      isAllowedSiteUrl(
        'http://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew',
      ),
      isFalse,
    );
    expect(
      isAllowedSiteUrl(
        'https://muse.ai@evil.example/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew',
      ),
      isFalse,
    );
    expect(isAllowedSiteUrl('javascript:alert(1)'), isFalse);
    expect(isAllowedSiteUrl('data:text/html,hi'), isFalse);
  });
  test('tampered base/config/deep link cannot move the app', () {
    expect(resolveSiteUrl(baseUrl: 'https://evil.example/phish'), base);
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: 'https://muse.ai/login'),
      base,
    );
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: 'https://evil.example/'),
      base,
    );
  });
  test('deep link injects only sanitised invite codes', () {
    final url = resolveSiteUrl(
      baseUrl: base,
      deepLink: 'diwexan://join?code=AB12&admin=1&next=https://evil.example',
    );
    expect(Uri.parse(url).queryParameters, {'code': 'AB12'});
    final bad = resolveSiteUrl(
      baseUrl: base,
      deepLink: 'diwexan://join?code=<script>',
    );
    expect(Uri.parse(bad).queryParameters.containsKey('code'), isFalse);
  });
  test('external allowlist: share + official releases only', () {
    expect(isAllowedExternalUrl('https://wa.me/?text=hi'), isTrue);
    expect(isAllowedExternalUrl('https://t.me/share/url?url=x'), isTrue);
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases/latest',
      ),
      isTrue,
    );
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases',
      ),
      isTrue,
    );
    // Path boundary: releasesXYZ / releases-evil are NOT the releases page.
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releasesXYZ',
      ),
      isFalse,
    );
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases-evil',
      ),
      isFalse,
    );
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases/%2e%2e/issues',
      ),
      isFalse,
    );
    expect(
      isAllowedExternalUrl('https://github.com/someone-else/evil'),
      isFalse,
    );
    expect(isAllowedExternalUrl('https://evil.example/'), isFalse);
    expect(
      isAllowedExternalUrl('intent://scan#Intent;scheme=zxing;end'),
      isFalse,
    );
    expect(isAllowedExternalUrl('file:///etc/passwd'), isFalse);
    expect(isAllowedExternalUrl('tel:+123'), isFalse);
  });
}

void errorHandlingTests() {
  const base =
      'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';
  test('diwexan://CODE host form is ignored (manifest is join-only)', () {
    // URI hosts are lowercased, so a host-as-code form would corrupt
    // case-sensitive codes; only diwexan://join/... is supported.
    expect(resolveSiteUrl(baseUrl: base, deepLink: 'diwexan://AB12'), base);
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: 'diwexan://evil?code=AB12'),
      base,
    );
  });
  test('network errors show offline, cancelled/non-network do not', () {
    WebResourceError err(WebResourceErrorType? t, [String d = 'x']) =>
        WebResourceError(
          errorCode: -6,
          description: d,
          errorType: t,
          isForMainFrame: true,
        );
    expect(isNetworkError(err(WebResourceErrorType.connect)), isTrue);
    expect(isNetworkError(err(WebResourceErrorType.hostLookup)), isTrue);
    expect(isNetworkError(err(WebResourceErrorType.timeout)), isTrue);
    expect(isNetworkError(err(WebResourceErrorType.badUrl)), isFalse);
    expect(
      isNetworkError(err(WebResourceErrorType.unsupportedScheme)),
      isFalse,
    );
    expect(
      isNetworkError(err(WebResourceErrorType.unknown, 'net::ERR_ABORTED')),
      isFalse,
    );
    expect(
      isNetworkError(err(WebResourceErrorType.connect, 'net::ERR_CANCELED')),
      isFalse,
    );
  });
  test('main-frame HTTP error detected, subresource/status ignored', () {
    HttpResponseError http(String uri, int status) => HttpResponseError(
      request: WebResourceRequest(uri: Uri.parse(uri)),
      response: WebResourceResponse(uri: Uri.parse(uri), statusCode: status),
    );
    expect(isMainFrameHttpError(http(base, 500), base), isTrue);
    expect(isMainFrameHttpError(http('$base?code=AB12', 404), base), isTrue);
    expect(isMainFrameHttpError(http(base, 200), base), isFalse);
    expect(
      isMainFrameHttpError(http('https://muse.ai/assets/app.js', 404), base),
      isFalse,
    );
    expect(
      isMainFrameHttpError(http('https://evil.example/s/x', 500), base),
      isFalse,
    );
  });
  test('unknown error type is network only with a network description', () {
    WebResourceError err(WebResourceErrorType? t, String d) => WebResourceError(
      errorCode: -1,
      description: d,
      errorType: t,
      isForMainFrame: true,
    );
    expect(
      isNetworkError(err(WebResourceErrorType.unknown, 'renderer crashed')),
      isFalse,
    );
    expect(isNetworkError(err(null, 'something odd')), isFalse);
    expect(
      isNetworkError(
        err(WebResourceErrorType.unknown, 'net::ERR_NAME_NOT_RESOLVED'),
      ),
      isTrue,
    );
    expect(isNetworkError(err(null, 'net::ERR_INTERNET_DISCONNECTED')), isTrue);
  });
  test('attemptLoad always resets starting flag, even on throw', () async {
    final flags = <bool>[];
    expect(await attemptLoad(() async {}, flags.add), isTrue);
    expect(flags, [true, false]);
    flags.clear();
    expect(
      await attemptLoad(() async => throw StateError('channel'), flags.add),
      isFalse,
    );
    // Regression: _starting must not stick true after a throwing
    // loadRequest, or connectivity auto-retry stays disabled.
    expect(flags, [true, false]);
  });
  test('site sub-path allowed, sibling paths rejected', () {
    expect(isAllowedSiteUrl('$base/room/AB12'), isTrue);
    expect(isAllowedSiteUrl('${base}extra'), isFalse);
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: '$base/room?code=AB12'),
      '$base/room?code=AB12',
    );
  });
  test('encoded dot-segment traversal is rejected', () {
    // Dart Uri normalises %2e%2e away, but WebView/server may not agree;
    // the raw path is checked, so every encoded form is refused.
    expect(isAllowedSiteUrl('$base/%2e%2e\\other'), isFalse);
    expect(isAllowedSiteUrl('$base/room/%2E%2E/%2e%2e/evil'), isFalse);
    expect(isAllowedSiteUrl('$base/.%2e/other'), isFalse);
    expect(isAllowedSiteUrl('$base/%2e/other'), isFalse);
    expect(isAllowedSiteUrl('$base/..%2fother'), isFalse);
    expect(isAllowedSiteUrl('$base/%2e%2e\\other'), isFalse);
    expect(isAllowedSiteUrl('$base/%252e%252e/other'), isFalse);
    expect(isAllowedSiteUrl('$base/room/../other'), isFalse);
    expect(isAllowedSiteUrl('$base/./room'), isFalse);
    expect(hasEncodedPathTrick('$base/room/AB12'), isFalse);
    expect(hasEncodedPathTrick('$base?code=AB12'), isFalse);
    // Devin round 7: %3f (?), %23 (#), %00 (NUL) and multi-encoded
    // forms are caught by decode-and-compare passes, at any depth.
    expect(isAllowedSiteUrl('$base/room%3fcode=EVIL'), isFalse);
    expect(isAllowedSiteUrl('$base/room%23invite=EVIL'), isFalse);
    expect(isAllowedSiteUrl('$base/room%00/evil'), isFalse);
    expect(hasEncodedPathTrick('$base/%25252e%25252e/evil'), isTrue);
    expect(hasEncodedPathTrick('$base/%2525252e%2525252e/evil'), isTrue);
    expect(hasEncodedPathTrick('$base/room%252f..%252fevil'), isTrue);
    expect(hasEncodedPathTrick('$base/room%253fcode=EVIL'), isTrue);
    expect(hasEncodedPathTrick('$base/room%252300'), isTrue);
    expect(hasEncodedPathTrick('$base/room%2500'), isTrue);
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases/%25252e%25252e/issues',
      ),
      isFalse,
    );
    // Harmless encodings and dotted file names are NOT tricks.
    expect(hasEncodedPathTrick('$base/room/%41B12'), isFalse);
    expect(
      isAllowedExternalUrl(
        'https://github.com/hedimuhamadhaji-png/Diwexan/releases/download/test-29/diwexan-test.apk',
      ),
      isTrue,
    );
    // A deep link trying it falls back to the safe base page.
    expect(resolveSiteUrl(baseUrl: base, deepLink: '$base/%2e%2e/login'), base);
  });
  test('HTTP error on tracked allowed subpath shows fallback', () {
    HttpResponseError http(String uri, int status) => HttpResponseError(
      request: WebResourceRequest(uri: Uri.parse(uri)),
      response: WebResourceResponse(uri: Uri.parse(uri), statusCode: status),
    );
    // _currentUrl tracks subpath navigations (onPageStarted/onUrlChange),
    // so the comparison is against the subpath actually being loaded.
    expect(
      isMainFrameHttpError(http('$base/room/AB12', 500), '$base/room/AB12'),
      isTrue,
    );
    expect(
      isMainFrameHttpError(http('$base/room/AB12', 404), '$base/room/AB12'),
      isTrue,
    );
    // A different page's error is not the current page's error.
    expect(isMainFrameHttpError(http('$base/room/AB12', 500), base), isFalse);
  });
  test('config body reader enforces its size cap', () async {
    expect(
      await readCappedBody(
        Stream.fromIterable([
          [104, 105],
        ]),
      ),
      'hi',
    );
    expect(
      await readCappedBody(
        Stream.fromIterable([
          [1, 2, 3],
          [4, 5, 6],
        ]),
        maxBytes: 4,
      ),
      isNull,
    );
    expect(await readCappedBody(const Stream.empty()), '');
  });
  test('connectivity and cache file helpers', () {
    expect(hasNetwork([ConnectivityResult.none]), isFalse);
    expect(hasNetwork([ConnectivityResult.bluetooth]), isFalse);
    expect(hasNetwork([ConnectivityResult.vpn]), isFalse);
    expect(hasNetwork([ConnectivityResult.other]), isFalse);
    expect(
      hasNetwork([ConnectivityResult.vpn, ConnectivityResult.mobile]),
      isTrue,
    );
    expect(hasNetwork([ConnectivityResult.ethernet]), isTrue);
    expect(
      hasNetwork([ConnectivityResult.none, ConnectivityResult.wifi]),
      isTrue,
    );
    expect(
      cacheFileIn(Directory('/data/app')).path,
      '/data/app/diwexan_url.txt',
    );
  });
}

void staleCallbackTests() {
  const base =
      'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';
  test('stale callbacks from a superseded load are ignored', () {
    final loads = LoadTracker();
    loads.begin('$base?code=OLD1');
    expect(loads.acceptStarted('$base?code=OLD1'), isTrue);
    expect(loads.acceptProgress(), isTrue);
    // Retry/deep link supersedes it before it finishes.
    loads.beginPending();
    expect(loads.acceptProgress(), isFalse);
    expect(loads.acceptFinished('$base?code=OLD1'), isFalse);
    expect(loads.isStaleError('$base?code=OLD1'), isTrue);
    expect(loads.isStaleError(null), isTrue);
    loads.expect('$base?code=NEW2');
    // Late callbacks from the old load still do not touch the new one.
    expect(loads.acceptStarted('$base?code=OLD1'), isFalse);
    expect(loads.acceptFinished('$base?code=OLD1'), isFalse);
    expect(loads.acceptProgress(), isFalse);
    expect(loads.isStaleError('$base?code=OLD1'), isTrue);
    // The new load's own callbacks are accepted, exactly once.
    expect(loads.acceptStarted('$base?code=NEW2'), isTrue);
    expect(loads.acceptProgress(), isTrue);
    expect(loads.acceptFinished('$base?code=NEW2'), isTrue);
    expect(loads.acceptFinished('$base?code=NEW2'), isFalse);
    expect(loads.acceptProgress(), isFalse);
  });
  test('about:blank is never a page, a finish or an error', () {
    final loads = LoadTracker();
    loads.begin(base);
    expect(isAboutUrl('about:blank'), isTrue);
    expect(isAboutUrl('about:srcdoc'), isTrue);
    expect(isAllowedSiteUrl('about:blank'), isFalse);
    expect(loads.acceptStarted('about:blank'), isFalse);
    expect(loads.acceptFinished('about:blank'), isFalse);
    expect(loads.isStaleError('about:blank'), isTrue);
    expect(loads.acceptStarted(base), isTrue);
    expect(loads.acceptFinished(base), isTrue);
  });
  test('isSamePageUrl normalises query order and trailing &', () {
    // Devin round 7: raw query comparison made these different pages.
    expect(isSamePageUrl('$base?code=A', '$base?code=A&'), isTrue);
    expect(isSamePageUrl('$base?code=A&&', '$base?code=A'), isTrue);
    expect(isSamePageUrl('$base?code=A&join=B', '$base?join=B&code=A'), isTrue);
    expect(isSamePageUrl('$base?code=A#invite=A', '$base?code=A'), isTrue);
    expect(isSamePageUrl(base, '$base?'), isTrue);
    // Genuinely different queries are still different pages, and
    // duplicate parameters count (multiset, not set).
    expect(isSamePageUrl('$base?code=A', '$base?code=B'), isFalse);
    expect(isSamePageUrl('$base?code=A&code=B', '$base?code=A'), isFalse);
    expect(isSamePageUrl('$base?code=A&code=B', '$base?code=B&code=A'), isTrue);
    expect(isSamePageUrl('$base/room', base), isFalse);
  });
  test('page navigation adopts a new generation; error blocks finish', () {
    final loads = LoadTracker();
    loads.begin(base);
    expect(loads.adoptNavigation(base), isFalse); // the load we issued
    loads.acceptStarted(base);
    loads.acceptFinished(base);
    expect(loads.adoptNavigation('$base/room/AB12'), isTrue);
    expect(loads.acceptStarted('$base/room/AB12'), isTrue);
    expect(loads.isStaleError('$base/room/AB12'), isFalse);
    loads.markError();
    expect(loads.acceptFinished('$base/room/AB12'), isFalse);
    expect(loads.acceptProgress(), isFalse);
  });
  test('lookalike hosts and dangerous schemes are rejected', () {
    expect(isAllowedSiteUrl(base.replaceFirst('muse.ai', 'muse.ai.')), isFalse);
    expect(
      isAllowedSiteUrl(base.replaceFirst('muse.ai', 'muse.ai.evil.example')),
      isFalse,
    );
    expect(isAllowedSiteUrl(base.replaceFirst('https', 'file')), isFalse);
    expect(isAllowedSiteUrl('content://com.example/1'), isFalse);
    expect(isAllowedSiteUrl('$base?next=https://evil.example'), isFalse);
    expect(isAllowedSiteUrl('$base?code=AB12&code=EVIL'), isFalse);
    expect(isAllowedSiteUrl('$base?code=../etc'), isFalse);
    expect(isAllowedExternalUrl('https://t.me/somechannel'), isFalse);
    expect(isAllowedExternalUrl('https://wa.me/123456'), isFalse);
    expect(
      isAllowedExternalUrl('https://api.whatsapp.com/send?text=hi'),
      isTrue,
    );
    expect(isAllowedExternalUrl('javascript:alert(1)'), isFalse);
    expect(isAllowedExternalUrl('data:text/html,hi'), isFalse);
  });
  test('https invite link is sanitised, never used verbatim', () {
    final url = resolveSiteUrl(
      baseUrl: base,
      deepLink: '$base?code=AB12&next=https://evil.example&admin=1',
    );
    // next= makes the link itself untrusted: fall back to the safe base.
    expect(url, base);
    final clean = resolveSiteUrl(
      baseUrl: '$base?code=AB12&tracking=xyz#section',
      deepLink: '$base?join=CD34&utm_source=x#invite=CD34',
    );
    expect(Uri.parse(clean).queryParameters, {'join': 'CD34'});
    expect(Uri.parse(clean).fragment, 'invite=CD34');
    final dup = resolveSiteUrl(
      baseUrl: base,
      deepLink: 'diwexan://join?code=AB12&code=EVIL',
    );
    expect(Uri.parse(dup).queryParameters.containsKey('code'), isFalse);
    expect(
      resolveSiteUrl(baseUrl: base, deepLink: 'diwexan://join/evil/AB12'),
      base,
    );
  });
}
