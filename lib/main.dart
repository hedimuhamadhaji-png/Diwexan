import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Diwexan Test — the app IS the website.
/// Full-screen WebView loading the published Diwexan site exactly as-is.
/// Launch loads the built-in/cached URL immediately; app-config.json in
/// the GitHub repo is refreshed in the background for the NEXT launch.
/// Honest limit: the exact-link allowlist below pins scheme/host/path,
/// so the config can only ever supply the SAME published page (e.g. a
/// query/fragment variant) — it cannot move the app to a new published
/// page. Changing the page itself needs a new APK with a new allowlist.
/// A bundled offline fallback (icon, name, copyright, retry) shows when
/// there is no connection or the site is not published yet.
const _configUrl =
    'https://raw.githubusercontent.com/hedimuhamadhaji-png/Diwexan/main/app-config.json';
const _builtInUrl = String.fromEnvironment(
  'DIWEXAN_URL',
  defaultValue: 'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew',
);

/// Exact-link allowlist (security panel): the app may only ever load this
/// one published Diwexan page (plus its invite query/fragment). A config
/// file, QR code or web page can never point the app at another site —
/// not even another muse.ai page — so a fake login/phishing page cannot
/// be shown inside the app. Changing the published link needs a new APK.
const _sitePath =
    '/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew';

/// True when the RAW path (before Uri normalisation, which silently
/// resolves %2e%2e away) contains an encoded dot/slash/backslash/
/// question-mark/hash/NUL or a literal dot segment, at ANY encoding
/// depth. Android WebView / the server may decode these differently
/// from Dart, so any of them is rejected outright: the one allowed
/// page and its invite subpaths never need them.
///
/// Decode-and-compare (Devin round 7): instead of a regex list that
/// misses %3f/%23/%00 and triple-encoded forms like %25252e, the raw
/// path is percent-decoded one pass at a time and re-checked after
/// every pass, so %252e, %25252e and deeper all surface as %2e and
/// are caught. A path still changing after 5 passes is absurdly
/// multi-encoded and rejected too -- no legitimate allowed URL is
/// encoded even once.
bool hasEncodedPathTrick(String url) {
  final schemeEnd = url.indexOf('://');
  if (schemeEnd < 0) return true;
  final rest = url.substring(schemeEnd + 3);
  final slash = rest.indexOf('/');
  if (slash < 0) return false;
  var current = rest
      .substring(slash)
      .split('?')
      .first
      .split('#')
      .first
      .toLowerCase();
  const tricks = [
    '%2e', // encoded dot, incl. %2e%2e traversal
    '%2f', // encoded slash inside a segment
    '%5c', // encoded backslash
    '%3f', // encoded '?' -- could smuggle a query past the path check
    '%23', // encoded '#' -- could smuggle a fragment
    '%00', // encoded NUL -- truncates paths in some native layers
  ];
  for (var pass = 0; pass < 5; pass++) {
    if (tricks.any(current.contains) ||
        current.contains(r'\') ||
        current.contains('\x00') ||
        current.split('/').any((seg) => seg == '.' || seg == '..')) {
      return true;
    }
    final decoded = _percentDecodeOnce(current);
    if (decoded == current) return false;
    current = decoded.toLowerCase();
  }
  return true; // still decoding after 5 passes: reject
}

/// One percent-decoding pass; invalid escapes (%zz, trailing %) are
/// left untouched, so an unchanged result means "fully decoded".
String _percentDecodeOnce(String s) => s.replaceAllMapped(
  RegExp(r'%([0-9a-f]{2})'),
  (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
);

/// True for about:blank and every other about: URL. The WebView's
/// initial blank page is not the site: it must never count as loaded,
/// as an error, or as a navigation the app approves.
bool isAboutUrl(String? url) =>
    url != null && Uri.tryParse(url.trim())?.scheme == 'about';

/// Invite parameters that may ride in a URL, and only in strict
/// room-code format. Everything else (redirect/next/url/… open-redirect
/// parameters, admin flags, tracking junk) is dropped or rejected.
const _inviteKeys = ['code', 'join', 'invite'];
final _codePattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');
const _redirectKeys = {
  'next',
  'redirect',
  'redirect_uri',
  'return',
  'returnurl',
  'return_url',
  'url',
  'continue',
  'goto',
  'target',
  'dest',
  'destination',
  'callback',
};

/// Whitelisted invite parameters from [uri], each present at most once
/// and matching the strict code format; anything else is dropped.
Map<String, String> sanitizedInviteParams(Uri uri) {
  final out = <String, String>{};
  for (final key in _inviteKeys) {
    final values = uri.queryParametersAll[key];
    if (values != null &&
        values.length == 1 &&
        _codePattern.hasMatch(values.single)) {
      out[key] = values.single;
    }
  }
  return out;
}

bool isAllowedSiteUrl(String url) {
  // No whitespace/control/backslash tricks: browsers and WebView may
  // strip or reinterpret them differently from Dart's parser.
  if (url != url.trim() ||
      url.contains(RegExp(r'[\s\\\x00-\x1f\x7f]')) ||
      hasEncodedPathTrick(url)) {
    return false;
  }
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  // Exact host only: lookalikes (evil.muse.ai, muse.ai.evil.example,
  // muse.ai. with trailing dot, punycode/homographs), non-https
  // schemes (javascript:/data:/file:/intent:), embedded credentials
  // and non-standard ports are all rejected.
  if (uri.scheme != 'https' ||
      uri.host != 'muse.ai' ||
      uri.userInfo.isNotEmpty ||
      (uri.port != 0 && uri.port != 443) ||
      !(uri.path == _sitePath || uri.path.startsWith('$_sitePath/'))) {
    return false;
  }
  // No open-redirect parameters, and invite parameters only once each
  // in strict code format (no param injection via a crafted link).
  for (final entry in uri.queryParametersAll.entries) {
    if (_redirectKeys.contains(entry.key.toLowerCase())) return false;
    if (_inviteKeys.contains(entry.key) &&
        (entry.value.length != 1 ||
            !_codePattern.hasMatch(entry.value.single))) {
      return false;
    }
  }
  return true;
}

/// External links that may leave the app (share targets + the official
/// APK release page). Everything else is blocked, never opened: arbitrary
/// intent/file/javascript/data links from web content are refused.
bool isAllowedExternalUrl(String url) {
  if (url != url.trim() || url.contains(RegExp(r'[\s\\\x00-\x1f\x7f]'))) {
    return false;
  }
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      (uri.port != 0 && uri.port != 443) ||
      hasEncodedPathTrick(url)) {
    return false;
  }
  // Share targets only, at their exact share paths — not any page on
  // those hosts (a t.me/<channel> or wa.me/<number> link from web
  // content must not open outside the app).
  const sharePaths = {
    'wa.me': {'', '/'},
    'api.whatsapp.com': {'/send'},
    't.me': {'/share/url'},
    'telegram.me': {'/share/url'},
  };
  if (sharePaths[uri.host]?.contains(uri.path) ?? false) return true;
  // Path boundary: exactly .../releases or .../releases/<...> — never
  // .../releasesXYZ — and no encoded traversal tricks in the raw path.
  const releases = '/hedimuhamadhaji-png/Diwexan/releases';
  return uri.host == 'github.com' &&
      (uri.path == releases || uri.path.startsWith('$releases/'));
}

const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0B3B39);
const cream = Color(0xFFF7EEDD);

final _inviteFragment = RegExp(r'^invite=[A-Za-z0-9_-]{1,64}$');

/// Rebuild an allowed site URL keeping only whitelisted, strictly
/// formatted invite parameters and an invite fragment. A config file,
/// cache or scanned QR link can therefore never smuggle redirect or
/// other parameters into the page the app loads.
String _sanitizeSiteUrl(String url) {
  final uri = Uri.parse(url);
  return _rebuildSiteUrl(uri, sanitizedInviteParams(uri), uri.fragment);
}

/// Rebuild a site URL from scheme/host/path only, plus the given
/// whitelisted invite parameters and (only if strictly formatted) an
/// invite fragment. Built from scratch on purpose: Uri.replace with a
/// null query/fragment KEEPS the original ones, so ?foo=bar#section
/// used to survive sanitising (Devin round 6). A fresh Uri with no
/// query/fragment arguments has neither -- non-whitelisted query and
/// fragment are explicitly removed, never inherited.
String _rebuildSiteUrl(Uri uri, Map<String, String> q, String fragment) {
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    path: uri.path,
    queryParameters: q.isEmpty ? null : q,
    fragment: _inviteFragment.hasMatch(fragment) ? fragment : null,
  ).toString();
}

/// Resolve the URL to load. The QR/invite deep link is applied LAST, on top
/// of the cached/built-in site URL, so its invite code is never lost.
/// Only whitelisted invite parameters survive, in strict code format —
/// from the base/config AND from the deep link alike.
String resolveSiteUrl({required String baseUrl, String? deepLink}) {
  // A tampered cache/config can never move the app off the exact site,
  // and even a valid one only keeps sanitised invite parameters.
  final safeBase = isAllowedSiteUrl(baseUrl)
      ? _sanitizeSiteUrl(baseUrl)
      : _builtInUrl;
  if (deepLink == null || deepLink.isEmpty || deepLink.length > 2048) {
    return safeBase;
  }
  final uri = Uri.tryParse(deepLink.trim());
  if (uri == null) return safeBase;
  if (uri.scheme == 'https') {
    // Scanned invite link: same exact page (subpaths included), but
    // rebuilt with only sanitised invite parameters — never used
    // verbatim, so ?next=https://evil.example cannot ride along.
    return isAllowedSiteUrl(deepLink.trim())
        ? _sanitizeSiteUrl(deepLink.trim())
        : safeBase;
  }
  if (uri.scheme != 'diwexan' || uri.userInfo.isNotEmpty || uri.port != 0) {
    return safeBase;
  }
  final base = Uri.parse(safeBase);
  // Only invite codes may ride in from a deep link, sanitised; arbitrary
  // query parameters are dropped.
  final q = sanitizedInviteParams(base)..addAll(sanitizedInviteParams(uri));
  // Only diwexan://join/XXXX and diwexan://join?code=XXXX are supported,
  // matching the manifest intent-filter (host 'join'). A host-as-code
  // form (diwexan://XXXX) is deliberately NOT supported: Android never
  // delivers it, and URI hosts are lowercased, which would corrupt
  // case-sensitive invite codes. Host 'join' is the action, not a code,
  // and must not pollute the query.
  if (uri.host != 'join') return safeBase;
  if (!q.containsKey('code') &&
      !q.containsKey('join') &&
      !q.containsKey('invite')) {
    final segments = uri.pathSegments.where((e) => e.isNotEmpty).toList();
    if (segments.length == 1 && _codePattern.hasMatch(segments.single)) {
      q['code'] = segments.single;
    }
  }
  // Rebuilt from scratch (see _rebuildSiteUrl): a junk deep-link
  // fragment removes even a base invite fragment instead of inheriting
  // it, and an empty invite map leaves no query at all.
  return _rebuildSiteUrl(base, q, uri.fragment);
}

/// Same page for callback matching: scheme/host/path/query equal,
/// fragment ignored (in-page anchors are not a new load). The query
/// is compared NORMALISED (Devin round 7): parameters sorted, empty
/// segments from a trailing/double '&' dropped, percent-encoding
/// decoded -- so ?code=A& and ?b=2&code=A vs ?code=A&b=2 are the
/// same page and no longer cause a needless load-generation bump.
/// Duplicate parameters are kept as a multiset, so ?code=A&code=B
/// still differs from ?code=A.
bool isSamePageUrl(String a, String b) {
  final ua = Uri.tryParse(a);
  final ub = Uri.tryParse(b);
  if (ua == null || ub == null) return false;
  int normPort(Uri u) =>
      (u.scheme == 'https' && u.port == 443) ||
          (u.scheme == 'http' && u.port == 80)
      ? 0
      : u.port;
  return ua.scheme == ub.scheme &&
      ua.host == ub.host &&
      normPort(ua) == normPort(ub) &&
      ua.path == ub.path &&
      _normalizedQuery(ua) == _normalizedQuery(ub);
}

String _normalizedQuery(Uri uri) {
  final pairs = <String>[];
  uri.queryParametersAll.forEach((key, values) {
    for (final value in values) {
      pairs.add('$key=$value');
    }
  });
  pairs.sort();
  return pairs.join('&');
}

/// Load-generation token guarding every WebView callback. Each load the
/// app starts (launch, retry, deep link) and each allowed main-frame
/// navigation the page itself makes begins a new generation; callbacks
/// belonging to an older load — a late page-finished, progress tick or
/// error from the page a retry/deep link just superseded — are stale
/// and ignored instead of flipping the new load's state. about:blank
/// callbacks are always ignored: the blank page is never the site.
class LoadTracker {
  int generation = 0;
  String? expectedUrl;
  int _startedGeneration = 0;
  int _finishedGeneration = 0;
  int _errorGeneration = 0;

  /// A load is being prepared (e.g. cache read) but not yet issued:
  /// every callback until [expect] is from the previous load.
  int beginPending() {
    expectedUrl = null;
    return ++generation;
  }

  /// The load for the current generation is issued for [url].
  void expect(String url) => expectedUrl = url;

  int begin(String url) {
    final gen = beginPending();
    expect(url);
    return gen;
  }

  bool get _startedCurrent => _startedGeneration == generation;

  /// Main-frame navigation request for an allowed URL. Returns true
  /// when it is a NEW load (page-initiated navigation) that begins a
  /// fresh generation; false when it is the load we just issued.
  bool adoptNavigation(String url) {
    if (expectedUrl != null &&
        isSamePageUrl(url, expectedUrl!) &&
        !_startedCurrent) {
      return false;
    }
    begin(url);
    return true;
  }

  /// Page-started: only for the expected page, or (after that page
  /// started) an allowed redirect target within the same generation.
  bool acceptStarted(String url) {
    if (isAboutUrl(url) || !isAllowedSiteUrl(url)) return false;
    if (expectedUrl == null) return false;
    if (!_startedCurrent && !isSamePageUrl(url, expectedUrl!)) return false;
    _startedGeneration = generation;
    expectedUrl = url;
    return true;
  }

  /// Progress carries no URL, so it is only trusted once the current
  /// generation's page has actually started, and never after that
  /// generation finished or errored.
  bool acceptProgress() =>
      _startedCurrent &&
      _finishedGeneration != generation &&
      _errorGeneration != generation;

  /// Page-finished: stale finishes (superseded load, about:blank,
  /// duplicates, a finish after this generation already errored) are
  /// ignored and must not mark the site loaded or clear an invite.
  bool acceptFinished(String url) {
    if (isAboutUrl(url) || !isAllowedSiteUrl(url)) return false;
    if (_errorGeneration == generation || _finishedGeneration == generation) {
      return false;
    }
    if (expectedUrl == null) return false;
    if (!_startedCurrent && !isSamePageUrl(url, expectedUrl!)) return false;
    _finishedGeneration = generation;
    expectedUrl = url;
    return true;
  }

  /// Whether an error for [url] (null when the platform gives none)
  /// belongs to the current load. Checked without marking, so a
  /// cancelled-navigation error we ignore cannot block a later finish.
  bool isStaleError(String? url) {
    if (isAboutUrl(url)) return true;
    if (_startedCurrent) return false;
    if (url == null || expectedUrl == null) return true;
    return !isSamePageUrl(url, expectedUrl!);
  }

  void markError() => _errorGeneration = generation;
}

/// True when a main-frame resource error means "no usable connection"
/// and the Kurdish offline fallback should show. Cancelled navigations
/// (a new load superseding the old one) and non-network errors such as
/// a malformed URL must not flip the app offline.
bool isNetworkError(WebResourceError error) {
  final description = error.description.toUpperCase();
  if (description.contains('ERR_ABORTED') ||
      description.contains('ERR_CANCELED') ||
      description.contains('ERR_CANCELLED') ||
      description.contains('CANCEL')) {
    return false;
  }
  return switch (error.errorType) {
    WebResourceErrorType.connect ||
    WebResourceErrorType.hostLookup ||
    WebResourceErrorType.timeout ||
    WebResourceErrorType.io ||
    WebResourceErrorType.failedSslHandshake ||
    WebResourceErrorType.tooManyRequests => true,
    // Unknown/untyped errors are only "network" when the description
    // actually names a network failure; a renderer glitch must not
    // masquerade as offline (it still gets the retry fallback via the
    // non-network path, which also drops a broken pending invite).
    WebResourceErrorType.unknown || null =>
      description.contains('ERR_NAME_NOT_RESOLVED') ||
          description.contains('ERR_CONNECTION') ||
          description.contains('ERR_INTERNET_DISCONNECTED') ||
          description.contains('ERR_TIMED_OUT') ||
          description.contains('ERR_NETWORK') ||
          description.contains('ERR_ADDRESS_UNREACHABLE'),
    _ => false,
  };
}

/// True when an HTTP error response is for the main site page itself
/// (not a subresource), so a muse.ai 4xx/5xx/maintenance page shows the
/// Kurdish retry fallback instead of looking like a loaded site.
bool isMainFrameHttpError(HttpResponseError error, String siteUrl) {
  final status = error.response?.statusCode ?? 0;
  if (status < 400) return false;
  final uri = error.request?.uri ?? error.response?.uri;
  if (uri == null) return false;
  return uri.scheme == 'https' &&
      uri.host == 'muse.ai' &&
      uri.path == Uri.parse(siteUrl).path;
}

/// True when connectivity results say a real internet-capable network
/// is available again. Bluetooth/VPN/other alone do not count: a VPN
/// result accompanies its underlying wifi/mobile/ethernet result, and
/// counting it alone would auto-retry into a still-dead connection.
bool hasNetwork(List<ConnectivityResult> results) => results.any(
  (r) =>
      r == ConnectivityResult.wifi ||
      r == ConnectivityResult.mobile ||
      r == ConnectivityResult.ethernet,
);

/// Runs [load], reporting the starting state through [setStarting].
/// The flag is always reset in a finally, even when [load] throws
/// (platform-channel failure), so connectivity auto-retry can never be
/// disabled permanently by a stuck "starting" flag. Returns whether
/// the load was accepted.
Future<bool> attemptLoad(
  Future<void> Function() load,
  void Function(bool) setStarting,
) async {
  setStarting(true);
  try {
    await load();
    return true;
  } catch (_) {
    return false;
  } finally {
    setStarting(false);
  }
}

/// Read a response body with a hard size cap: returns null as soon as
/// more than [maxBytes] arrive, so a hostile or broken config endpoint
/// cannot stream forever into memory. The caller adds the timeout and
/// force-closes the client in a finally, so the socket always dies.
Future<String?> readCappedBody(
  Stream<List<int>> body, {
  int maxBytes = 16 * 1024,
}) async {
  final bytes = <int>[];
  await for (final chunk in body) {
    bytes.addAll(chunk);
    if (bytes.length > maxBytes) return null;
  }
  return utf8.decode(bytes);
}

/// The cached site-URL file inside the app support directory (private to
/// the app, not cleared like the system temp directory).
File cacheFileIn(Directory dir) => File('${dir.path}/diwexan_url.txt');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: teal,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const DiwexanApp());
}

class DiwexanApp extends StatelessWidget {
  const DiwexanApp({super.key, this.loadSite = true});
  final bool loadSite;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Diwexan Test',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Vazirmatn',
      fontFamilyFallback: const ['NotoSansArabic'],
      scaffoldBackgroundColor: teal,
      colorScheme: ColorScheme.fromSeed(
        seedColor: teal,
        brightness: Brightness.dark,
      ),
    ),
    home: SitePage(loadSite: loadSite),
  );
}

enum _Phase { loading, site, offline }

class SitePage extends StatefulWidget {
  const SitePage({super.key, this.loadSite = true});
  final bool loadSite;
  @override
  State<SitePage> createState() => _SitePageState();
}

class _SitePageState extends State<SitePage> {
  static const _links = MethodChannel('diwexan/links');

  // QR/invite deep link, kept until its page finishes loading, so an
  // offline -> retry reloads the same invite instead of the bare site.
  // It is cleared once delivered, and also when the server itself
  // answers with an error (the invite reached the site and failed, so
  // retrying it forever would loop); a pure network failure keeps it.
  String? _pendingDeepLink;

  // Set on a main-frame load error / load timeout. While set, a late
  // onPageFinished (Android finishing its own error page) must NOT flip
  // the app back to the site phase.
  bool _mainFrameError = false;
  // Generation token: callbacks from a superseded load are stale and
  // ignored (see LoadTracker).
  final _loads = LoadTracker();
  bool _starting = false;

  _Phase _phase = _Phase.loading;

  // ONE controller for the page's whole life: retries and deep links
  // reload it instead of creating a new WebViewController each time
  // (which leaked the old platform view on every _start()).
  WebViewController? _controller;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _loadTimeout;
  Future<File>? _cacheFileFuture;
  String _siteUrl = _builtInUrl;
  // The allowed URL the WebView is currently on (initial/deep-link load
  // plus later allowed in-app subpath navigations, tracked via
  // onNavigationRequest/onPageStarted/onUrlChange). HTTP-error fallback
  // compares against THIS, so an allowed subpath returning 4xx/5xx
  // shows the Kurdish retry page instead of the remote error page.
  String _currentUrl = _builtInUrl;
  bool _configRefreshInFlight = false;
  bool _pageLoaded = false;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    if (widget.loadSite) {
      _controller = _createController();
      // Auto-retry: when the network comes back while the offline
      // fallback is showing, reload without waiting for a tap.
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        if (hasNetwork(results) &&
            _phase == _Phase.offline &&
            !_starting &&
            mounted) {
          unawaited(_start());
        }
      });
      _links.setMethodCallHandler((call) async {
        if (!mounted) return;
        if (call.method == 'onLink' && call.arguments is String) {
          _pendingDeepLink = call.arguments as String;
          await _start();
        }
      });
      () async {
        try {
          final link = await _links.invokeMethod<String>('initialLink');
          if (link != null && link.isNotEmpty) _pendingDeepLink = link;
        } catch (_) {}
        if (mounted) await _start();
      }();
    } else {
      _phase = _Phase.offline;
    }
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    unawaited(_connectivitySub?.cancel());
    _links.setMethodCallHandler(null);
    super.dispose();
  }

  WebViewController _createController() {
    // EXPLICIT SIGN-OFF (Devin round 7; HeDi approved fixing all
    // faults 29 December 2026): unrestricted JavaScript is REQUIRED
    // -- the Diwexan website is a JavaScript game and does not run
    // without it. The residual risk is accepted knowingly: an XSS /
    // content injection on the one allowed muse.ai page would run
    // JS inside the WebView. What bounds it: NO JavascriptChannel /
    // JS bridge is registered anywhere in this app (the only
    // MethodChannel, diwexan/links, is native<->Dart and page JS
    // cannot invoke it), so page JS cannot reach native code, files
    // or intents; file/content access and geolocation are off below;
    // and main-frame navigation is pinned to the exact page by the
    // allowlist. Do not add a JS bridge without re-doing this review.
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(teal)
      // Pinch-zoom ON for accessibility (Devin round 7): players with
      // low vision must be able to zoom the board/text. Layout note:
      // zooming pans the page instead of reflowing it, so a zoomed
      // board can sit partly off-screen until pinched back -- check
      // on a real phone that double-tap/pinch back restores the full
      // board cleanly (the site viewport may also cap zoom itself).
      ..enableZoom(true)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            // Exact-link allowlist: only the published Diwexan page loads
            // inside the app. Allowlisted share/release links open in their
            // own app; every other link (other muse.ai pages, about:blank,
            // data:, javascript:, file:, intent:, unknown hosts) is blocked.
            if (isAllowedSiteUrl(req.url)) {
              if (req.isMainFrame) {
                _currentUrl = req.url;
                // A page-initiated navigation is a new load generation,
                // so the previous page's late callbacks become stale.
                if (_loads.adoptNavigation(req.url)) {
                  _mainFrameError = false;
                  _pageLoaded = false;
                  if (mounted) setState(() => _progress = 0);
                  _armLoadTimeout(_loads.generation);
                }
              }
              return NavigationDecision.navigate;
            }
            if (req.isMainFrame && isAllowedExternalUrl(req.url)) {
              unawaited(_links.invokeMethod('openExternal', {'url': req.url}));
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            // Stale starts (superseded load) and about:blank never move
            // the tracked URL or the load state.
            if (_loads.acceptStarted(url)) _currentUrl = url;
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null &&
                !isAboutUrl(url) &&
                isAllowedSiteUrl(url) &&
                !_loads.isStaleError(url)) {
              _currentUrl = url;
            }
          },
          onProgress: (p) {
            if (!mounted || !_loads.acceptProgress()) return;
            // Progress is not proof of load: never set _pageLoaded here, or
            // a stalled/error page would suppress the offline fallback.
            setState(() => _progress = p);
          },
          onPageFinished: (url) {
            // Stale/duplicate/about:blank finishes are ignored: they
            // must not mark the new load loaded, clear its pending
            // invite, or cancel its timeout.
            if (!mounted || _mainFrameError || !_loads.acceptFinished(url)) {
              return;
            }
            _currentUrl = url;
            _pageLoaded = true;
            _pendingDeepLink = null; // invite delivered; later retries plain
            _loadTimeout?.cancel();
            setState(() {
              _phase = _Phase.site;
              _progress = 100;
            });
          },
          onHttpError: (error) {
            // Server answered with an error page: show the Kurdish retry
            // fallback, not the error page as if it were the site. The
            // invite reached the server, so clear it instead of looping.
            // A stale load's HTTP error must not offline the new load.
            final uri = error.request?.uri ?? error.response?.uri;
            if (!mounted ||
                _loads.isStaleError(uri?.toString()) ||
                !isMainFrameHttpError(error, _currentUrl)) {
              return;
            }
            _pendingDeepLink = null;
            _goOffline();
          },
          onWebResourceError: (e) {
            if (e.isForMainFrame != true ||
                !mounted ||
                _loads.isStaleError(e.url)) {
              return;
            }
            if (isNetworkError(e)) {
              // No connection: keep the pending invite for the retry.
              _goOffline();
            } else if (!e.description.toUpperCase().contains('CANCEL') &&
                !e.description.toUpperCase().contains('ERR_ABORTED')) {
              // Non-network main-frame failure (bad URL, unsupported
              // scheme, ...): fallback, and drop the pending invite so a
              // broken link cannot loop on every retry.
              _pendingDeepLink = null;
              _goOffline();
            }
            // Cancelled navigation: a newer load superseded this one;
            // ignore it completely.
          },
        ),
      );
    // Android hardening: hardware-accelerated WebView (manifest), DOM
    // storage on by default, no tap needed for game sounds, and the
    // page gets no file access, no content-provider access, no
    // geolocation and no mixed content. With file access off, the
    // deprecated file-access-from-file-URLs / universal-access-from-
    // file-URLs settings (not exposed by the plugin, off by default
    // on modern Android) have nothing to act on: file:// and
    // content:// URLs cannot be loaded by the page at all, and the
    // navigation allowlist above blocks them as main-frame loads too.
    // Subresource loads themselves cannot be allowlisted by
    // onNavigationRequest (main frame only); these settings plus the
    // exact-page main-frame allowlist are the available tightening.
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      // Kept deliberately (reviewed Devin round 7): game sounds --
      // dice, tiles, turn alerts -- must play when the OPPONENT
      // moves, with no tap on this phone, so requiring a user
      // gesture would silence exactly the sounds that matter.
      // Accepted risk: the one allowed page could autoplay audio;
      // it is our own game page and its sounds are the feature.
      // If game sounds are ever removed, flip this back to true.
      unawaited(platform.setMediaPlaybackRequiresUserGesture(false));
      unawaited(platform.setUseWideViewPort(true));
      unawaited(platform.setAllowFileAccess(false));
      unawaited(platform.setAllowContentAccess(false));
      unawaited(platform.setGeolocationEnabled(false));
      unawaited(platform.setMixedContentMode(MixedContentMode.neverAllow));
    }
    return controller;
  }

  void _goOffline() {
    _mainFrameError = true;
    _loads.markError();
    _pageLoaded = false;
    _loadTimeout?.cancel();
    if (mounted) setState(() => _phase = _Phase.offline);
  }

  /// 25s load timeout for one generation only: a superseded load's
  /// timer can never offline the load that replaced it.
  void _armLoadTimeout(int generation) {
    _loadTimeout?.cancel();
    _loadTimeout = Timer(const Duration(seconds: 25), () {
      if (mounted &&
          generation == _loads.generation &&
          !_pageLoaded &&
          _phase == _Phase.site) {
        _goOffline();
      }
    });
  }

  Future<String> _fetchConfigUrl() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client
          .getUrl(Uri.parse(_configUrl))
          .timeout(const Duration(seconds: 10));
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return '';
      // Body read is time-capped AND size-capped: a stalled or endless
      // body can no longer hang this fetch (and its socket) forever.
      final body = await readCappedBody(res)
          .timeout(const Duration(seconds: 10));
      if (body == null) return '';
      final data = jsonDecode(body);
      if (data is Map && data['url'] is String) {
        final url = (data['url'] as String).trim();
        // Exact-link allowlist: a compromised config cannot redirect the app.
        return isAllowedSiteUrl(url) ? url : '';
      }
      return '';
    } catch (_) {
      return '';
    } finally {
      client.close(force: true);
    }
  }

  Future<File> get _cacheFile =>
      _cacheFileFuture ??= getApplicationSupportDirectory().then(cacheFileIn);

  Future<void> _refreshConfigInBackground() async {
    // Never block first paint on GitHub: load baked/cached URL instantly,
    // refresh config silently for the next launch. Single-flight: rapid
    // retries must not stack up parallel config fetches.
    if (_configRefreshInFlight) return;
    _configRefreshInFlight = true;
    try {
      final url = await _fetchConfigUrl();
      if (url.isNotEmpty) {
        try {
          await (await _cacheFile).writeAsString(url);
        } catch (_) {}
      }
    } finally {
      _configRefreshInFlight = false;
    }
  }

  Future<void> _start() async {
    final controller = _controller;
    if (controller == null || !mounted) return;
    // New generation before any await: callbacks from the previous
    // load are stale from this moment, even during the cache read.
    final generation = _loads.beginPending();
    _starting = true;
    _mainFrameError = false;
    _pageLoaded = false;
    _progress = 0;
    _loadTimeout?.cancel();
    var baseUrl = _builtInUrl;
    try {
      final cached = (await (await _cacheFile).readAsString()).trim();
      // Allowlist validation on read: a tampered cache is ignored.
      if (isAllowedSiteUrl(cached)) baseUrl = cached;
    } catch (_) {}
    // Deep link applied last: the cached URL can never erase the QR code.
    _siteUrl = resolveSiteUrl(baseUrl: baseUrl, deepLink: _pendingDeepLink);
    _currentUrl = _siteUrl;
    if (generation == _loads.generation) _loads.expect(_siteUrl);
    unawaited(_refreshConfigInBackground());
    if (!mounted || generation != _loads.generation) {
      // Generation guard: a superseded load must not clear a newer
      // load's flag (same guard as the attemptLoad callback below).
      if (generation == _loads.generation) _starting = false;
      return;
    }
    // Reuse the one controller: a deep link or retry just loads the new
    // URL into the existing WebView instead of leaking a new one.
    // attemptLoad resets _starting in a finally even if loadRequest
    // throws, so auto-retry is never stuck off; the generation guard
    // stops a superseded load clearing a newer load's flag.
    final accepted = await attemptLoad(
      () => controller.loadRequest(Uri.parse(_siteUrl)),
      (v) {
        if (generation == _loads.generation) _starting = v;
      },
    );
    if (!mounted || generation != _loads.generation) return;
    if (!accepted) {
      // Platform refused the load: Kurdish retry fallback instead of
      // a blank site phase. Pending invite kept for the retry.
      _goOffline();
      return;
    }
    setState(() => _phase = _Phase.site);
    _armLoadTimeout(generation);
  }

  Future<void> _retry() async {
    // Keep _pendingDeepLink: retrying an offline QR invite reloads the
    // same invite (code intact), not the bare built-in site URL.
    await _start();
  }

  @override
  Widget build(BuildContext context) {
    final showSite = _phase == _Phase.site && _controller != null;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final c = _controller;
        if (showSite && c != null && await c.canGoBack()) {
          if (mounted) await c.goBack();
        } else if (mounted) {
          await SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: teal,
        body: SafeArea(
          child: showSite
              ? Stack(
                  children: [
                    WebViewWidget(controller: _controller!),
                    if (_progress < 100)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(
                          value: _progress == 0 ? null : _progress / 100,
                          minHeight: 3,
                          color: gold,
                          backgroundColor: teal,
                        ),
                      ),
                  ],
                )
              : _Fallback(loading: _phase == _Phase.loading, onRetry: _retry),
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback({required this.loading, required this.onRetry});
  final bool loading;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    // Scrollable + min-height so the fallback never overflows on small
    // landscape screens or at large accessibility text sizes.
    child: LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Image.asset(
                    'assets/icon/icon.png',
                    width: 120,
                    height: 120,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'دیوەخان',
                  style: TextStyle(
                    color: cream,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'شوێنی چا، هاوڕێ و یارییەکانی دیوەخان',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: gold, fontSize: 16),
                ),
                const SizedBox(height: 28),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: loading
                      ? Semantics(
                          key: ValueKey('loading'),
                          liveRegion: true,
                          label: 'چاوەڕوان بە، بار دەکرێت',
                          child: const CircularProgressIndicator(color: gold),
                        )
                      : Column(
                          key: const ValueKey('offline'),
                          children: [
                            const Text(
                              'پەیوەندی بە ئینتەرنێتەوە نییە',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: cream, fontSize: 18),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'ئینتەرنێتەکەت بپشکنە و دووبارە هەوڵ بدە',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: cream, fontSize: 14),
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed: onRetry,
                              style: FilledButton.styleFrom(
                                backgroundColor: gold,
                                foregroundColor: teal,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 40,
                                  vertical: 14,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              child: const Text('دووبارە هەوڵ بدە'),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 36),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: gold),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'وەشانی تاقیکاری',
                    style: TextStyle(color: gold, fontSize: 13),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cream, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
