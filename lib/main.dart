import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Diwexan Test — the app IS the website.
/// Full-screen WebView loading the published Diwexan site exactly as-is.
/// The site URL is read at launch from app-config.json in the GitHub repo,
/// so publishing the site (or syncing a new version) needs no new APK.
/// A bundled offline fallback (icon, name, copyright, retry) shows when
/// there is no connection or the site is not published yet.
const _configUrl =
    'https://raw.githubusercontent.com/hedimuhamadhaji-png/Diwexan/main/app-config.json';
const _builtInUrl = String.fromEnvironment('DIWEXAN_URL');
const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0B3B39);
const cream = Color(0xFFF7EEDD);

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
  _Phase _phase = _Phase.loading;
  WebViewController? _controller;
  String _siteUrl = _builtInUrl;
  bool _pageLoaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.loadSite) {
      _start();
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

  Future<void> _start() async {
    if (mounted) setState(() => _phase = _Phase.loading);
    if (_siteUrl.isEmpty) _siteUrl = await _fetchConfigUrl();
    if (!mounted) return;
    if (_siteUrl.isEmpty || !Uri.parse(_siteUrl).isAbsolute) {
      setState(() => _phase = _Phase.offline);
      return;
    }
    _pageLoaded = false;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(teal)
      ..enableZoom(false)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          _pageLoaded = true;
          if (mounted) setState(() => _phase = _Phase.site);
        },
        onWebResourceError: (e) {
          if (e.isForMainFrame == true && !_pageLoaded && mounted) {
            setState(() => _phase = _Phase.offline);
          }
        },
      ))
      ..loadRequest(Uri.parse(_siteUrl));
    setState(() {
      _controller = controller;
      _phase = _Phase.site;
    });
    // If the page never finishes (no connection), fall back offline.
    Timer(const Duration(seconds: 25), () {
      if (mounted && !_pageLoaded && _phase == _Phase.site) {
        setState(() => _phase = _Phase.offline);
      }
    });
  }

  Future<void> _retry() async {
    _siteUrl = _builtInUrl;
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
                  if (!_pageLoaded) const _Splash(showSpinner: true),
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

class _Splash extends StatelessWidget {
  const _Splash({this.showSpinner = false});
  final bool showSpinner;
  @override
  Widget build(BuildContext context) => Container(
        color: teal,
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Image.asset('assets/icon/icon.png', width: 120, height: 120),
          ),
          const SizedBox(height: 20),
          const Text('دیوەخان',
              style: TextStyle(color: cream, fontSize: 40, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('شوێنی چا، هاوڕێ و یارییەکانی دیوەخان',
              style: TextStyle(color: gold, fontSize: 16)),
          if (showSpinner) ...[
            const SizedBox(height: 28),
            const CircularProgressIndicator(color: gold),
          ],
        ]),
      );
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
