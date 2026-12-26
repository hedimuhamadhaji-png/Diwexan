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
/// resolves %2e%2e away) contains an encoded dot/slash/backslash or a
/// literal dot segment. Android WebView / the server may decode these
/// differently from Dart, so any of them is rejected outright: the one
/// allowed page and its invite subpaths never need them.
bool hasEncodedPathTrick(String url) {
  final schemeEnd = url.indexOf('://');
  if (schemeEnd < 0) return true;
  final rest = url.substring(schemeEnd + 3);
  final slash = rest.indexOf('/');
  if (slash < 0) return false;
  final rawPath = rest
      .substring(slash)
      .split('?')
      .first
      .split('#')
      .first
      .toLowerCase();
  if (rawPath.contains('%2e') || // encoded dot, incl. %2e%2e traversal
      rawPath.contains('%252e') || // double-encoded dot
      rawPath.contains('%2f') || // encoded slash inside a segment
      rawPath.contains('%5c') || // encoded backslash
      rawPath.contains(r'\')) {
    return true;
  }
  return rawPath.split('/').any((seg) => seg == '.' || seg == '..');
}

bool isAllowedSiteUrl(String url) {
  if (hasEncodedPathTrick(url)) return false;
  final uri = Uri.tryParse(url);
  if (uri == null) return false;
  return uri.scheme == 'https' &&
      uri.host == 'muse.ai' &&
      uri.userInfo.isEmpty &&
      (uri.port == 0 || uri.port == 443) &&
      (uri.path == _sitePath || uri.path.startsWith('$_sitePath/'));
}

/// External links that may leave the app (share targets + the official
/// APK release page). Everything else is blocked, never opened: arbitrary
/// intent/file/javascript/data links from web content are refused.
bool isAllowedExternalUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
    return false;
  }
  if (const {
    'wa.me',
    'api.whatsapp.com',
    't.me',
    'telegram.me',
  }.contains(uri.host)) {
    return true;
  }
  // Path boundary: exactly .../releases or .../releases/<...> — never
  // .../releasesXYZ — and no encoded traversal tricks in the raw path.
  const releases = '/hedimuhamadhaji-png/Diwexan/releases';
  return uri.host == 'github.com' &&
      !hasEncodedPathTrick(url) &&
      (uri.path == releases || uri.path.startsWith('$releases/'));
}

final _codePattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0B3B39);
const cream = Color(0xFFF7EEDD);

/// Resolve the URL to load. The QR/invite deep link is applied LAST, on top
/// of the cached/built-in site URL, so its code/query is never lost.
/// An https invite link is used exactly as scanned (query + fragment kept).
String resolveSiteUrl({required String baseUrl, String? deepLink}) {
  // A tampered cache/config can never move the app off the exact site.
  final safeBase = isAllowedSiteUrl(baseUrl) ? baseUrl : _builtInUrl;
  if (deepLink == null || deepLink.isEmpty) return safeBase;
  final uri = Uri.tryParse(deepLink);
  if (uri == null) return safeBase;
  if (uri.scheme == 'https') {
    return isAllowedSiteUrl(deepLink) ? deepLink : safeBase;
  }
  if (uri.scheme != 'diwexan') return safeBase;
  final base = Uri.parse(safeBase);
  // Only invite codes may ride in from a deep link, sanitised; arbitrary
  // query parameters are dropped.
  final q = Map<String, String>.from(base.queryParameters);
  for (final key in const ['code', 'join', 'invite']) {
    final value = uri.queryParameters[key];
    if (value != null && _codePattern.hasMatch(value)) q[key] = value;
  }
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
    if (segments.isNotEmpty && _codePattern.hasMatch(segments.last)) {
      q['code'] = segments.last;
    }
  }
  return base
      .replace(
        queryParameters: q.isEmpty ? null : q,
        fragment: RegExp(r'^invite=[A-Za-z0-9_-]{1,64}$').hasMatch(uri.fragment)
            ? uri.fragment
            : null,
      )
      .toString();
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
  int _loadGeneration = 0;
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
        await _start();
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
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(teal)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (req) {
            // Exact-link allowlist: only the published Diwexan page loads
            // inside the app. Allowlisted share/release links open in their
            // own app; every other link (other muse.ai pages, data:,
            // javascript:, file:, intent:, unknown hosts) is blocked.
            if (isAllowedSiteUrl(req.url) || req.url == 'about:blank') {
              if (req.isMainFrame && isAllowedSiteUrl(req.url)) {
                _currentUrl = req.url;
              }
              return NavigationDecision.navigate;
            }
            if (isAllowedExternalUrl(req.url)) {
              unawaited(_links.invokeMethod('openExternal', {'url': req.url}));
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            if (isAllowedSiteUrl(url)) _currentUrl = url;
          },
          onUrlChange: (change) {
            final url = change.url;
            if (url != null && isAllowedSiteUrl(url)) _currentUrl = url;
          },
          onProgress: (p) {
            if (!mounted) return;
            // Progress is not proof of load: never set _pageLoaded here, or
            // a stalled/error page would suppress the offline fallback.
            setState(() => _progress = p);
          },
          onPageFinished: (url) {
            if (isAllowedSiteUrl(url)) _currentUrl = url;
            if (!mounted || _mainFrameError) return;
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
            if (!mounted || !isMainFrameHttpError(error, _currentUrl)) return;
            _pendingDeepLink = null;
            _goOffline();
          },
          onWebResourceError: (e) {
            if (e.isForMainFrame != true || !mounted) return;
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
    // page gets no file access, no geolocation and no mixed content.
    // Subresource loads themselves cannot be allowlisted by
    // onNavigationRequest (main frame only); these settings plus the
    // exact-page main-frame allowlist are the available tightening.
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      unawaited(platform.setMediaPlaybackRequiresUserGesture(false));
      unawaited(platform.setUseWideViewPort(true));
      unawaited(platform.setAllowFileAccess(false));
      unawaited(platform.setGeolocationEnabled(false));
      unawaited(platform.setMixedContentMode(MixedContentMode.neverAllow));
    }
    return controller;
  }

  void _goOffline() {
    _mainFrameError = true;
    _pageLoaded = false;
    _loadTimeout?.cancel();
    if (mounted) setState(() => _phase = _Phase.offline);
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
    if (controller == null) return;
    final generation = ++_loadGeneration;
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
    unawaited(_refreshConfigInBackground());
    if (!mounted || generation != _loadGeneration) {
      // Generation guard: a superseded load must not clear a newer
      // load's flag (same guard as the attemptLoad callback below).
      if (generation == _loadGeneration) _starting = false;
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
        if (generation == _loadGeneration) _starting = v;
      },
    );
    if (!mounted || generation != _loadGeneration) return;
    if (!accepted) {
      // Platform refused the load: Kurdish retry fallback instead of
      // a blank site phase. Pending invite kept for the retry.
      _goOffline();
      return;
    }
    setState(() => _phase = _Phase.site);
    _loadTimeout = Timer(const Duration(seconds: 25), () {
      if (mounted &&
          generation == _loadGeneration &&
          !_pageLoaded &&
          _phase == _Phase.site) {
        _goOffline();
      }
    });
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
          await c.goBack();
        } else {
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
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Spacer(),
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Image.asset('assets/icon/icon.png', width: 120, height: 120),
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
          if (loading)
            const CircularProgressIndicator(color: gold)
          else ...[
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
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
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
  );
}
