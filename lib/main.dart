import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Diwexan Test — the app IS the website.
/// Full-screen WebView loading the published Diwexan site exactly as-is.
/// The site URL is read at launch from app-config.json in the GitHub repo,
/// so publishing the site (or syncing a new version) needs no new APK.
/// A bundled offline fallback (icon, name, copyright, retry) shows when
/// there is no connection or the site is not published yet.
const _configUrl =
    'https://raw.githubusercontent.com/hedimuhamadhaji-png/Diwexan/main/app-config.json';
const _builtInUrl = String.fromEnvironment('DIWEXAN_URL',
    defaultValue:
        'https://muse.ai/s/diwexan-pl7rixrfcxdxy7/noAeWk6tzfaXHXHbqzt_17zzK28Qc0WLijB-T67RHew');
const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0B3B39);
const cream = Color(0xFFF7EEDD);


/// Resolve the URL to load. The QR/invite deep link is applied LAST, on top
/// of the cached/built-in site URL, so its code/query is never lost.
/// An https invite link is used exactly as scanned (query + fragment kept).
String resolveSiteUrl({required String baseUrl, String? deepLink}) {
  if (deepLink == null || deepLink.isEmpty) return baseUrl;
  final uri = Uri.tryParse(deepLink);
  if (uri == null) return baseUrl;
  if (uri.scheme == 'https' && uri.host == 'muse.ai') return deepLink;
  if (uri.scheme != 'diwexan') return baseUrl;
  final base = Uri.parse(baseUrl);
  final q = Map<String, String>.from(base.queryParameters)
    ..addAll(uri.queryParameters);
  // diwexan://join/XXXX or diwexan://XXXX -> code=XXXX (host 'join' is the
  // action, not a code, and must not pollute the query).
  final segments = uri.pathSegments.where((e) => e.isNotEmpty).toList();
  if (!q.containsKey('code') && !q.containsKey('join') && !q.containsKey('invite')) {
    if (segments.isNotEmpty) {
      q['code'] = segments.last;
    } else if (uri.host.isNotEmpty &&
        !const {'join', 'invite', 'open'}.contains(uri.host)) {
      q['code'] = uri.host;
    }
  }
  return base
      .replace(
        queryParameters: q.isEmpty ? null : q,
        fragment: uri.fragment.isEmpty ? null : uri.fragment,
      )
      .toString();
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: teal,
    statusBarIconBrightness: Brightness.light,
  ));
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
          colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark),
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
  // QR/invite deep link, kept until its page finishes loading successfully,
  // so offline -> retry reloads the same invite instead of the bare site.
  String? _pendingDeepLink;
  // Set on a main-frame load error / load timeout. While set, a late
  // onPageFinished (Android finishing its own error page) must NOT flip
  // the app back to the site phase.
  bool _mainFrameError = false;
  int _loadGeneration = 0;

  _Phase _phase = _Phase.loading;
  WebViewController? _controller;
  String _siteUrl = _builtInUrl;
  bool _pageLoaded = false;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    if (widget.loadSite) {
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

  Future<String> _fetchConfigUrl() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(_configUrl));
      req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return '';
      final body = await res.transform(utf8.decoder).join();
      final data = jsonDecode(body);
      if (data is Map && data['url'] is String) return (data['url'] as String).trim();
      return '';
    } catch (_) {
      return '';
    } finally {
      client.close(force: true);
    }
  }

  File get _cacheFile => File('${Directory.systemTemp.path}/diwexan_url.txt');

  Future<void> _refreshConfigInBackground() async {
    // Never block first paint on GitHub: load baked/cached URL instantly,
    // refresh config silently for the next launch.
    final url = await _fetchConfigUrl();
    if (url.isNotEmpty) {
      try { await _cacheFile.writeAsString(url); } catch (_) {}
    }
  }

  Future<void> _start() async {
    final generation = ++_loadGeneration;
    _mainFrameError = false;
    _pageLoaded = false;
    _progress = 0;
    var baseUrl = _builtInUrl;
    try {
      final cached = (await _cacheFile.readAsString()).trim();
      if (cached.startsWith('https://')) baseUrl = cached;
    } catch (_) {}
    // Deep link applied last: the cached URL can never erase the QR code.
    _siteUrl = resolveSiteUrl(baseUrl: baseUrl, deepLink: _pendingDeepLink);
    unawaited(_refreshConfigInBackground());
    if (!mounted || generation != _loadGeneration) return;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(teal)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (req) {
          final u = Uri.tryParse(req.url);
          final host = u?.host ?? '';
          final internal = host == 'muse.ai' || host.endsWith('.muse.ai') ||
              req.url.startsWith('about:') || req.url.startsWith('data:');
          if (internal) return NavigationDecision.navigate;
          // WhatsApp/Telegram/share and any other external link opens in
          // its own app instead of trapping the user in the WebView.
          unawaited(_links.invokeMethod('openExternal', {'url': req.url}));
          return NavigationDecision.prevent;
        },
        onProgress: (p) {
          if (!mounted || generation != _loadGeneration) return;
          // Progress is not proof of load: never set _pageLoaded here, or
          // a stalled/error page would suppress the offline fallback.
          setState(() => _progress = p);
        },
        onPageFinished: (_) {
          if (!mounted || generation != _loadGeneration) return;
          if (_mainFrameError) return; // error page finishing: stay offline
          _pageLoaded = true;
          _pendingDeepLink = null; // invite delivered; later retries are plain
          setState(() { _phase = _Phase.site; _progress = 100; });
        },
        onWebResourceError: (e) {
          if (e.isForMainFrame == true &&
              mounted &&
              generation == _loadGeneration) {
            _mainFrameError = true;
            _pageLoaded = false;
            setState(() => _phase = _Phase.offline);
          }
        },
      ))
      ..loadRequest(Uri.parse(_siteUrl));
    // Android: hardware-accelerated WebView (manifest), DOM storage on by
    // default, no tap needed for game sounds.
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      unawaited(platform.setMediaPlaybackRequiresUserGesture(false));
      unawaited(platform.setUseWideViewPort(true));
    }
    setState(() { _controller = controller; _phase = _Phase.site; });
    Timer(const Duration(seconds: 25), () {
      if (mounted &&
          generation == _loadGeneration &&
          !_pageLoaded &&
          _phase == _Phase.site) {
        _mainFrameError = true;
        setState(() => _phase = _Phase.offline);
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
              ? Stack(children: [
                  WebViewWidget(controller: _controller!),
                  if (_progress < 100)
                    Positioned(
                      top: 0, left: 0, right: 0,
                      child: LinearProgressIndicator(
                        value: _progress == 0 ? null : _progress / 100,
                        minHeight: 3, color: gold, backgroundColor: teal,
                      ),
                    ),
                ])
              : _Fallback(
                  loading: _phase == _Phase.loading,
                  onRetry: _retry,
                ),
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
          child: Column(children: [
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset('assets/icon/icon.png', width: 120, height: 120),
            ),
            const SizedBox(height: 20),
            const Text('دیوەخان',
                style: TextStyle(color: cream, fontSize: 40, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('شوێنی چا، هاوڕێ و یارییەکانی دیوەخان',
                textAlign: TextAlign.center,
                style: TextStyle(color: gold, fontSize: 16)),
            const SizedBox(height: 28),
            if (loading)
              const CircularProgressIndicator(color: gold)
            else ...[
              const Text('پەیوەندی بە ئینتەرنێتەوە نییە',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cream, fontSize: 18)),
              const SizedBox(height: 8),
              const Text('ئینتەرنێتەکەت بپشکنە و دووبارە هەوڵ بدەرەوە',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: cream, fontSize: 14)),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: teal,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                child: const Text('دووبارە هەوڵ بدەرەوە'),
              ),
            ],
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: gold),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text('وەشانی تێست', style: TextStyle(color: gold, fontSize: 13)),
            ),
            const SizedBox(height: 10),
            const Text('© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون',
                textAlign: TextAlign.center,
                style: TextStyle(color: cream, fontSize: 12)),
          ]),
        ),
      );
}
