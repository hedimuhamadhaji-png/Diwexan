import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';

void main() => runApp(const DiwexanApp());
const gold = Color(0xFFD4AF37);
const teal = Color(0xFF0B3B39);
const cream = Color(0xFFF7EEDD);

class S {
  static String lang = 'ku';
  static bool get rtl => lang != 'en';
  static String t(String ku, String ar, String en) => lang == 'ku' ? ku : lang == 'ar' ? ar : en;
}

class Wallet {
  static int cups = 1000;
  static Set<String> themes = {'flag'};
  static String theme = 'flag';
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    cups = p.getInt('cups') ?? 1000;
    theme = p.getString('theme') ?? 'flag';
    themes = (p.getStringList('themes') ?? ['flag']).toSet();
    S.lang = p.getString('lang') ?? 'ku';
  }
  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('cups', cups);
    await p.setString('theme', theme);
    await p.setStringList('themes', themes.toList());
    await p.setString('lang', S.lang);
  }
}

class DiwexanApp extends StatefulWidget {
  const DiwexanApp({super.key});
  @override State<DiwexanApp> createState() => _AppState();
}
class _AppState extends State<DiwexanApp> {
  bool ready = false;
  @override void initState() { super.initState(); Wallet.load().then((_) => setState(() => ready = true)); }
  @override Widget build(BuildContext context) => MaterialApp(
    title: 'Diwexan Test', debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, fontFamily: 'Vazirmatn', fontFamilyFallback: const ['NotoSansArabic'],
      scaffoldBackgroundColor: const Color(0xFF062B29),
      colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark)),
    home: ready ? Lobby(onLang: () => setState(() {})) : const Scaffold(body: Center(child: CircularProgressIndicator())),
  );
}

Widget dirWrap(Widget child) => Directionality(textDirection: S.rtl ? TextDirection.rtl : TextDirection.ltr, child: child);

class Lobby extends StatefulWidget {
  final VoidCallback onLang;
  const Lobby({super.key, required this.onLang});
  @override State<Lobby> createState() => _LobbyState();
}
class _LobbyState extends State<Lobby> {
  void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  Future<void> play(String game) async {
    if (Wallet.cups < 50) { snack(S.t('پیاڵەت کەمە — ڕیکلامی تێست ببینە','أكوابك قليلة','Not enough cups')); return; }
    Wallet.cups -= 50; await Wallet.save();
    if (!mounted) return;
    final Widget page = switch (game) {
      'domino' => const DominoPage(),
      'backgammon' => const BackgammonPage(),
      'okey' => const OkeyPage(),
      _ => const LudoPage(),
    };
    final won = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => page));
    if (won == true) Wallet.cups += 90;
    await Wallet.save();
    if (mounted) setState(() {});
  }

  // One-line text that shrinks instead of wrapping/clipping.
  Widget _oneLine(String text, TextStyle style, {AlignmentGeometry align = AlignmentDirectional.centerStart}) =>
    Align(alignment: align, child: FittedBox(fit: BoxFit.scaleDown, alignment: align,
      child: Text(text, maxLines: 1, softWrap: false, style: style)));

  BoxDecoration _gloss(List<Color> colors, {double radius = 24, Color? border}) => BoxDecoration(
    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border ?? gold.withValues(alpha: .45), width: 1.2),
    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 7))],
  );

  Widget _shine({double radius = 24}) => Positioned.fill(child: IgnorePointer(child: DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius),
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.center,
        colors: [Colors.white.withValues(alpha: .14), Colors.white.withValues(alpha: 0)])))));

  @override Widget build(BuildContext context) {
    final games = [
      ('domino','دۆمینە','الدومينو','Dominoes',S.t('یەکەم کەس بگاتە ١٠١ خاڵ دەباتەوە • بەشداری: ٥٠ پیاڵە','أول من يصل إلى ١٠١ • المشاركة: ٥٠ كوبًا','First to 101 wins • Stake: 50 cups'), const Color(0xFF0E5A4C)),
      ('backgammon','تاوڵە','الطاولة','Backgammon',S.t('١ بە ١ (٢ یاریزان) • بەشداری: ٥٠ پیاڵە','١ ضد ١ • المشاركة: ٥٠ كوبًا','1v1 (2 players) • Stake: 50 cups'), const Color(0xFF6B3A14)),
      ('okey','ئۆکەی','أوكي','Okey',S.t('یاری ئۆنلاین، لەگەڵ هاوڕێیان، بەرامبەر کۆمپیوتەر','العب عبر الإنترنت، مع الأصدقاء، ضد الكمبيوتر','Online, with friends, vs computer'), const Color(0xFF14335E)),
      ('ludo','لودۆ','لودو','Ludo',S.t('١ بە ١ • ٤ تاک • بەشداری: ٥٠ پیاڵە','١ ضد ١ • المشاركة: ٥٠ كوبًا','1v1 • 4 players • Stake: 50 cups'), const Color(0xFF5E1F3C)),
    ];
    return dirWrap(Scaffold(body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF0A3D38), Color(0xFF062B29), Color(0xFF041E1C)])),
      child: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 22), children: [
        _hero(),
        const SizedBox(height: 14),
        _cupsBar(),
        const SizedBox(height: 18),
        for (final g in games) ...[_gameCard(g), const SizedBox(height: 16)],
        _themes(),
        const SizedBox(height: 20),
        _gifts(),
        const SizedBox(height: 24),
        Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(color: gold.withValues(alpha: .16), borderRadius: BorderRadius.circular(20),
            border: Border.all(color: gold.withValues(alpha: .55))),
          child: Text(S.t('وەشانی تێست','نسخة تجريبية','Test version'),
            style: const TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 13)))),
        const SizedBox(height: 8),
        _oneLine('© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون',
          const TextStyle(color: Colors.white60, fontSize: 12.5), align: Alignment.center),
      ])),
    )));
  }

  Widget _hero() => Stack(children: [
    // faint golden sun watermark, like the web lobby
    PositionedDirectional(end: -30, top: -34, child: IgnorePointer(
      child: CustomPaint(size: const Size(170, 170), painter: _SunPainter()))),
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gold, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 5))]),
          child: ClipRRect(borderRadius: BorderRadius.circular(16),
            child: Image.asset('assets/icon/icon.png', width: 66, height: 66, fit: BoxFit.cover))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _oneLine(S.t('دیوەخان','الديوان','Diwexan'),
            const TextStyle(fontSize: 42, height: 1.15, fontWeight: FontWeight.bold, color: gold)),
          _oneLine(S.t('شوێنی چا، هاوڕێ و یارییەکانی دیوەخان','مكان الشاي والأصدقاء والألعاب','Tea, friends and Diwexan games'),
            const TextStyle(color: cream, fontSize: 15.5)),
        ])),
      ]),
      const SizedBox(height: 14),
      // language segmented pill — its own row so it never squeezes the title
      Container(padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .28), borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: .14))),
        child: Row(children: [
          for (final l in ['ku','ar','en'])
            Expanded(child: GestureDetector(
              onTap: () async { S.lang = l; await Wallet.save(); widget.onLang(); setState(() {}); },
              child: Container(height: 38, alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: S.lang == l ? const LinearGradient(colors: [Color(0xFFE8C766), Color(0xFFC49A2B)]) : null,
                  borderRadius: BorderRadius.circular(12)),
                child: Text(l == 'ku' ? 'کوردی' : l == 'ar' ? 'عربي' : 'EN',
                  style: TextStyle(color: S.lang == l ? const Color(0xFF2A1E05) : Colors.white70,
                    fontWeight: FontWeight.bold, fontSize: 15))))),
        ])),
    ]),
  ]);

  Widget _cupsBar() => Stack(children: [
    Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: _gloss(const [Color(0xFF14524A), Color(0xFF0A332F)], radius: 22),
      child: Row(children: [
        Container(width: 52, height: 52, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [Color(0xFFF3D98B), Color(0xFFC49A2B)]),
            border: Border.all(color: Colors.white.withValues(alpha: .5)),
            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4))]),
          child: const Text('🍵', style: TextStyle(fontSize: 27))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _oneLine(S.t('پیاڵەی زێڕین','الأكواب الذهبية','Golden Tea Cups'),
            const TextStyle(color: Colors.white70, fontSize: 13.5)),
          _oneLine('${Wallet.cups}', const TextStyle(color: cream, fontSize: 26, height: 1.1, fontWeight: FontWeight.bold)),
        ])),
        _goldButton(S.t('ڕیکلام ببینە','شاهد إعلانًا','Watch ad'), () async {
          Wallet.cups += 100; await Wallet.save(); setState(() {});
          snack(S.t('ڕیکلامی تێست: +١٠٠ پیاڵە (پارەی ڕاستەقینە نییە)','إعلان تجريبي: +١٠٠','Test ad: +100 cups'));
        }, height: 46, fontSize: 15),
      ])),
    _shine(radius: 22),
  ]);

  Widget _goldButton(String label, VoidCallback onTap, {double height = 54, double fontSize = 18}) =>
    Container(height: height, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFFF0D27A), Color(0xFFD4AF37), Color(0xFFB8912A)]),
        border: Border.all(color: const Color(0xFFFFE9A8), width: 1),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 5))]),
      child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap,
        child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, softWrap: false,
            style: TextStyle(color: const Color(0xFF2A1E05), fontSize: fontSize, fontWeight: FontWeight.bold))))))));

  Widget _glassButton(String label, IconData icon, VoidCallback onTap) =>
    Container(height: 50, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: .09),
        border: Border.all(color: Colors.white.withValues(alpha: .28))),
      child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap,
        child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: const Color(0xFF9FE8DC), size: 20), const SizedBox(width: 7),
            Text(label, maxLines: 1, softWrap: false,
              style: const TextStyle(color: Color(0xFFCFF7EF), fontSize: 16, fontWeight: FontWeight.bold)),
          ])))))));

  Widget _gameCard((String, String, String, String, String, Color) g) => Stack(children: [
    Container(padding: const EdgeInsets.all(16),
      decoration: _gloss([g.$6, Color.lerp(g.$6, Colors.black, .45)!]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(width: 92, height: 76, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Colors.black.withValues(alpha: .32), Colors.black.withValues(alpha: .12)]),
              border: Border.all(color: gold.withValues(alpha: .5))),
            child: CustomPaint(painter: _GameArtPainter(g.$1))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _oneLine(S.t(g.$2, g.$3, g.$4),
              const TextStyle(fontSize: 30, height: 1.15, fontWeight: FontWeight.bold, color: cream)),
            const SizedBox(height: 3),
            _oneLine(g.$5, TextStyle(color: Colors.white.withValues(alpha: .82), fontSize: 14)),
          ])),
        ]),
        const SizedBox(height: 14),
        _goldButton(S.t('بەرامبەر کۆمپیوتەر','ضد الكمبيوتر','Vs Computer'), () => play(g.$1)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _glassButton(S.t('یاری ئۆنلاین','العب عبر الإنترنت','Play Online'), Icons.public,
            () => snack(S.t('یاری ئۆنلاین لە وەشانی تێستدا هێشتا نییە','اللعب عبر الإنترنت قريبًا','Online coming soon (test)')))),
          const SizedBox(width: 10),
          Expanded(child: _glassButton(S.t('لەگەڵ هاوڕێیان','مع الأصدقاء','With Friends'), Icons.people,
            () => snack(S.t('لەگەڵ هاوڕێیان لە وەشانی تێستدا هێشتا نییە','مع الأصدقاء قريبًا','Friends coming soon (test)')))),
        ]),
      ])),
    _shine(),
  ]);

  Widget _sectionTitle(String text) => Row(children: [
    Text(text, style: const TextStyle(color: cream, fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(width: 12),
    Expanded(child: Container(height: 1.4,
      decoration: BoxDecoration(gradient: LinearGradient(colors: [gold.withValues(alpha: .8), gold.withValues(alpha: 0)])))),
  ]);

  Widget _themes() {
    // All 12 designs, complete grid — nothing cut off, names never clipped.
    final themes = [
      ('flag','ئاڵای کوردستان',0), ('jemedani','جەمەدانی ڕەش و سپی',300),
      ('jemedani_red','جەمەدانی سوور',300), ('kilim','نەخشی فەرشی کوردی',350),
      ('citadel','قەڵای هەولێر',400), ('zagros','چیای زاگرۆس',400),
      ('teahouse','چایخانەی کوردی',450), ('newroz','ئاگری نەورۆز',500),
      ('pomegranate','هەناری هەڵەبجە',500), ('duhok','بەنداوی دهۆک',550),
      ('slemani','سلێمانی',550), ('gold','زێڕینی پاشایی',600),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle('${S.t('دیزاینی مێز','تصميم الطاولة','Table design')} (12)'),
      const SizedBox(height: 12),
      GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .8),
        itemCount: themes.length,
        itemBuilder: (_, i) {
          final th = themes[i];
          final owned = Wallet.themes.contains(th.$1), selected = Wallet.theme == th.$1;
          return GestureDetector(onTap: () async {
              if (!owned) {
                if (Wallet.cups < th.$3) { snack(S.t('پیاڵەت کەمە','أكوابك قليلة','Not enough cups')); return; }
                Wallet.cups -= th.$3; Wallet.themes.add(th.$1);
              }
              Wallet.theme = th.$1; await Wallet.save(); setState(() {});
            },
            child: Container(padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                color: Colors.white.withValues(alpha: .06),
                border: Border.all(color: selected ? gold : Colors.white.withValues(alpha: .18),
                  width: selected ? 2.4 : 1),
                boxShadow: selected
                  ? [BoxShadow(color: gold.withValues(alpha: .45), blurRadius: 12)]
                  : const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4))]),
              child: Column(children: [
                Expanded(child: Stack(children: [
                  Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: CustomPaint(painter: _ThemeArtPainter(th.$1), size: Size.infinite))),
                  if (selected) PositionedDirectional(end: 5, top: 5, child: Container(width: 24, height: 24,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2E9E5B)),
                    child: const Icon(Icons.check, color: Colors.white, size: 16))),
                  if (!owned) PositionedDirectional(start: 5, bottom: 5, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .75),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gold.withValues(alpha: .7))),
                    child: Text('🍵 ${th.$3}',
                      style: const TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.bold)))),
                ])),
                const SizedBox(height: 7),
                // full name, wraps to two lines — never clipped
                SizedBox(height: 34, child: Center(child: Text(th.$2,
                  textAlign: TextAlign.center, maxLines: 2, softWrap: true,
                  style: const TextStyle(color: cream, fontSize: 13, height: 1.25,
                    fontWeight: FontWeight.bold)))),
              ])));
        }),
    ]);
  }

  Widget _gifts() {
    final gifts = [('🍵','چای گەرم',10),('☕','قاوەی قەزوان',25),('🌼','گوڵە نێرگز',50),('🧣','جەمەدانی',100),('🗡️','خەنجەری زێڕین',250),('🔥','مەشخەڵی نەورۆز',500)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle(S.t('دیاری بنێرە','أرسل هدية','Send a gift')),
      const SizedBox(height: 12),
      GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .92,
        children: [
          for (final g in gifts)
            GestureDetector(onTap: () async {
                if (Wallet.cups < g.$3) { snack(S.t('پیاڵەت کەمە','أكوابك قليلة','Not enough cups')); return; }
                Wallet.cups -= g.$3; await Wallet.save(); setState(() {}); snack('${g.$1} ${g.$2} ✓');
              },
              child: Stack(children: [
                Container(padding: const EdgeInsets.all(8),
                  decoration: _gloss(const [Color(0xFF11463F), Color(0xFF082E2B)], radius: 18,
                    border: gold.withValues(alpha: .35)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 46, height: 46, alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: const RadialGradient(colors: [Color(0xFFF3D98B), Color(0xFFC49A2B)]),
                        border: Border.all(color: Colors.white.withValues(alpha: .45))),
                      child: Text(g.$1, style: const TextStyle(fontSize: 24))),
                    const SizedBox(height: 7),
                    _oneLine(g.$2, const TextStyle(color: cream, fontSize: 13.5, fontWeight: FontWeight.bold),
                      align: Alignment.center),
                    const SizedBox(height: 4),
                    Text('🍵 ${g.$3}', style: const TextStyle(color: gold, fontSize: 12.5, fontWeight: FontWeight.bold)),
                  ])),
                _shine(radius: 18),
              ])),
        ]),
    ]);
  }
}

// Golden 21-ray sun watermark (Kurdistan flag sun), very faint.
class _SunPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()..color = gold.withValues(alpha: .10)..strokeWidth = 5..strokeCap = StrokeCap.round;
    for (var i = 0; i < 21; i++) {
      final a = i * 2 * pi / 21;
      canvas.drawLine(c + Offset(cos(a), sin(a)) * 26, c + Offset(cos(a), sin(a)) * 78, p);
    }
    canvas.drawCircle(c, 24, Paint()..color = gold.withValues(alpha: .10));
  }
  @override bool shouldRepaint(covariant CustomPainter old) => false;
}

// Small glossy illustrations for the four game cards (drawn, no emoji).
class _GameArtPainter extends CustomPainter {
  final String game;
  const _GameArtPainter(this.game);
  @override void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ivory = Paint()..color = const Color(0xFFFFF8E7);
    final shadow = Paint()..color = Colors.black.withValues(alpha: .35);
    void rrect(Rect r, double rad, Paint p) => canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(rad)), p);
    void pips(Offset c, int n, double s) {
      final dot = Paint()..color = const Color(0xFF263238);
      final offs = switch (n) {
        1 => [Offset.zero], 2 => [const Offset(-1, -1), const Offset(1, 1)],
        3 => [const Offset(-1, -1), Offset.zero, const Offset(1, 1)],
        4 => [const Offset(-1, -1), const Offset(1, -1), const Offset(-1, 1), const Offset(1, 1)],
        5 => [const Offset(-1, -1), const Offset(1, -1), Offset.zero, const Offset(-1, 1), const Offset(1, 1)],
        _ => [const Offset(-1, -1), const Offset(1, -1), const Offset(-1, 0), const Offset(1, 0), const Offset(-1, 1), const Offset(1, 1)],
      };
      for (final o in offs) { canvas.drawCircle(c + o * s, 2.6, dot); }
    }
    switch (game) {
      case 'domino':
        for (final (dx, dy, a, b) in [(8.0, 16.0, 6, 3), (34.0, 8.0, 5, 5)]) {
          rrect(Rect.fromLTWH(dx + 2, dy + 3, 46, 30), 6, shadow);
          rrect(Rect.fromLTWH(dx, dy, 46, 30), 6, ivory);
          canvas.drawRect(Rect.fromLTWH(dx + 22, dy + 4, 2, 22), Paint()..color = gold);
          pips(Offset(dx + 11, dy + 15), a, 5.5);
          pips(Offset(dx + 35, dy + 15), b, 5.5);
        }
      case 'backgammon':
        rrect(Rect.fromLTWH(8, 10, w - 16, h - 20), 8, Paint()..color = const Color(0xFF8D5A2B));
        rrect(Rect.fromLTWH(12, 14, w - 24, h - 28), 6, Paint()..color = const Color(0xFFE8D3A8));
        for (var i = 0; i < 6; i++) {
          final x = 16.0 + i * (w - 32) / 6;
          final tri = Path()..moveTo(x, 16)..lineTo(x + (w - 32) / 6 - 2, 16)..lineTo(x + (w - 32) / 12 - 1, h / 2 - 4)..close();
          canvas.drawPath(tri, Paint()..color = i.isEven ? const Color(0xFF7A3B1E) : const Color(0xFF14524A));
        }
        for (final (cx, cy, col) in [(26.0, h - 24, const Color(0xFFFFF8E7)), (44.0, h - 24, const Color(0xFF222222)), (62.0, h - 24, const Color(0xFFFFF8E7))]) {
          canvas.drawCircle(Offset(cx, cy), 8, Paint()..color = col);
          canvas.drawCircle(Offset(cx, cy), 8, Paint()..style = PaintingStyle.stroke..color = gold..strokeWidth = 1.6);
        }
        rrect(Rect.fromLTWH(w - 34, h - 36, 22, 22), 5, ivory);
        pips(Offset(w - 23, h - 25), 5, 5);
      case 'okey':
        rrect(Rect.fromLTWH(8, h - 26, w - 16, 14), 4, Paint()..color = const Color(0xFF7A4A21));
        const cols = [Color(0xFFC62828), Color(0xFF1565C0), Color(0xFF263238), Color(0xFFB8860B)];
        for (var i = 0; i < 4; i++) {
          final x = 12.0 + i * 19;
          rrect(Rect.fromLTWH(x + 1.5, 14, 17, 34), 4, shadow);
          rrect(Rect.fromLTWH(x, 12, 17, 34), 4, ivory);
          final tp = TextPainter(text: TextSpan(text: '${[7, 13, 5, 9][i]}',
              style: TextStyle(color: cols[i], fontSize: 14, fontWeight: FontWeight.bold)),
            textDirection: TextDirection.ltr)..layout();
          tp.paint(canvas, Offset(x + (17 - tp.width) / 2, 18));
          canvas.drawCircle(Offset(x + 8.5, 40), 2.4, Paint()..color = cols[i]);
        }
      default: // ludo
        final cell = (w - 28) / 3;
        const cols = [Color(0xFFC62828), Color(0xFF2E9E5B), Color(0xFFF2C230), Color(0xFF1565C0)];
        final pos = [(0, 0), (2, 0), (0, 2), (2, 2)];
        for (var i = 0; i < 4; i++) {
          final r = Rect.fromLTWH(14 + pos[i].$1 * cell, 8 + pos[i].$2 * cell, cell - 4, cell - 4);
          rrect(r, 7, Paint()..color = cols[i]);
          canvas.drawCircle(r.center, 7, ivory);
          canvas.drawCircle(r.center, 7, Paint()..style = PaintingStyle.stroke..color = cols[i]..strokeWidth = 2.4);
        }
        rrect(Rect.fromLTWH(14 + cell, 8 + cell, cell - 4, cell - 4), 7, ivory);
        final star = TextPainter(text: const TextSpan(text: '★', style: TextStyle(color: Color(0xFFB8912A), fontSize: 17)),
          textDirection: TextDirection.ltr)..layout();
        star.paint(canvas, Offset(14 + cell + (cell - 4 - star.width) / 2, 8 + cell + (cell - 4 - star.height) / 2));
    }
  }
  @override bool shouldRepaint(covariant _GameArtPainter old) => old.game != game;
}

// Mini table-theme artwork.
class _ThemeArtPainter extends CustomPainter {
  final String theme;
  const _ThemeArtPainter(this.theme);
  @override void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    void fill(Color c) => canvas.drawRect(Offset.zero & size, Paint()..color = c);
    switch (theme) {
      case 'flag':
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), Paint()..color = const Color(0xFFD21034));
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), Paint()..color = Colors.white);
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3), Paint()..color = const Color(0xFF007A3D));
        final c = Offset(w / 2, h / 2);
        final p = Paint()..color = const Color(0xFFF2C230)..strokeWidth = 2.6..strokeCap = StrokeCap.round;
        for (var i = 0; i < 21; i++) {
          final a = i * 2 * pi / 21;
          canvas.drawLine(c + Offset(cos(a), sin(a)) * 8, c + Offset(cos(a), sin(a)) * 20, p);
        }
        canvas.drawCircle(c, 8, Paint()..color = const Color(0xFFF2C230));
      case 'jemedani':
        fill(const Color(0xFF1C1C1C));
        final p = Paint()..color = Colors.white.withValues(alpha: .85)..strokeWidth = 2;
        for (var x = -h; x < w; x += 12) {
          canvas.drawLine(Offset(x, 0), Offset(x + h, h), p);
          canvas.drawLine(Offset(x + h, 0), Offset(x, h), p);
        }
      case 'kilim':
        fill(const Color(0xFF0E3A3A));
        const cols = [Color(0xFFC4502B), Color(0xFFF2C230), Color(0xFF8E2F4F)];
        for (var i = 0; i < 3; i++) {
          final cx = w * (i + .5) / 3, cy = h / 2;
          for (var k = 0; k < 3; k++) {
            final s = 20.0 - k * 6;
            final d = Path()..moveTo(cx, cy - s)..lineTo(cx + s, cy)..lineTo(cx, cy + s)..lineTo(cx - s, cy)..close();
            canvas.drawPath(d, Paint()..color = cols[(i + k) % 3]);
          }
        }
      case 'citadel':
        final grad = Paint()..shader = const LinearGradient(colors: [Color(0xFFF2C230), Color(0xFFC4502B)])
          .createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        final sil = Paint()..color = const Color(0xFF4A2C14);
        final hill = Path()..moveTo(0, h)..lineTo(w * .28, h * .42)..lineTo(w * .72, h * .42)..lineTo(w, h)..close();
        canvas.drawPath(hill, sil);
        canvas.drawRect(Rect.fromLTWH(w * .36, h * .2, w * .28, h * .24), sil);
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(Rect.fromLTWH(w * .36 + i * w * .075, h * .13, w * .045, h * .09), sil);
        }
      case 'newroz':
        fill(const Color(0xFF2A0E04));
        for (final (fx, s, col) in [(.5, 30.0, const Color(0xFFE65100)), (.5, 21.0, const Color(0xFFF2C230)), (.38, 17.0, const Color(0xFFC62828)), (.62, 17.0, const Color(0xFFC62828))]) {
          final cx = w * fx;
          final flame = Path()..moveTo(cx, h * .88 - s * 1.7)
            ..quadraticBezierTo(cx + s * .75, h * .88 - s * .6, cx, h * .88)
            ..quadraticBezierTo(cx - s * .75, h * .88 - s * .6, cx, h * .88 - s * 1.7)..close();
          canvas.drawPath(flame, Paint()..color = col.withValues(alpha: .92));
        }
      case 'jemedani_red':
        fill(const Color(0xFF7A1020));
        final p = Paint()..color = Colors.white.withValues(alpha: .9)..strokeWidth = 2;
        for (var x = -h; x < w; x += 12) {
          canvas.drawLine(Offset(x, 0), Offset(x + h, h), p);
          canvas.drawLine(Offset(x + h, 0), Offset(x, h), p);
        }
      case 'zagros':
        final grad = Paint()..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF87CEEB), Color(0xFFF2C230)]).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        canvas.drawCircle(Offset(w * .78, h * .26), 11, Paint()..color = const Color(0xFFF2C230));
        for (final (base, peak, col) in [(.0, .18, const Color(0xFF4A6B8A)), (.35, .3, const Color(0xFF33506B)), (.65, .42, const Color(0xFF1E3A52))]) {
          final m = Path()..moveTo(w * base - 14, h)..lineTo(w * (base + .28), h * peak)
            ..lineTo(w * (base + .56), h)..close();
          canvas.drawPath(m, Paint()..color = col);
          final snow = Path()..moveTo(w * (base + .22), h * (peak + .14))
            ..lineTo(w * (base + .28), h * peak)..lineTo(w * (base + .34), h * (peak + .14))
            ..lineTo(w * (base + .28), h * (peak + .08))..close();
          canvas.drawPath(snow, Paint()..color = Colors.white);
        }
      case 'teahouse':
        fill(const Color(0xFF3E2708));
        final tp = TextPainter(text: const TextSpan(text: '🍵', style: TextStyle(fontSize: 40)),
          textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2 - 4));
        final steam = Paint()..color = Colors.white.withValues(alpha: .75)
          ..strokeWidth = 2.6..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
        for (final dx in [-12.0, 0.0, 12.0]) {
          final path = Path()..moveTo(w / 2 + dx, h * .3)
            ..quadraticBezierTo(w / 2 + dx + 6, h * .2, w / 2 + dx, h * .1);
          canvas.drawPath(path, steam);
        }
      case 'pomegranate':
        final grad = Paint()..shader = const RadialGradient(
          colors: [Color(0xFF8E1F3C), Color(0xFF3A0A18)]).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        final tp = TextPainter(text: const TextSpan(text: '🍎', style: TextStyle(fontSize: 38)),
          textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));
        for (var i = 0; i < 14; i++) {
          final a = i * 2 * pi / 14;
          canvas.drawCircle(Offset(w / 2 + cos(a) * w * .38, h / 2 + sin(a) * h * .38),
            3.2, Paint()..color = const Color(0xFFE85D75));
        }
      case 'duhok':
        final grad = Paint()..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF87CEEB), Color(0xFF1565C0)]).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        final dam = Path()..moveTo(w * .12, h)..lineTo(w * .3, h * .42)
          ..lineTo(w * .7, h * .42)..lineTo(w * .88, h)..close();
        canvas.drawPath(dam, Paint()..color = const Color(0xFF9E9E9E));
        final wave = Paint()..color = Colors.white.withValues(alpha: .8)
          ..strokeWidth = 2.4..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
        for (final yy in [.78, .88]) {
          final path = Path()..moveTo(w * .18, h * yy);
          for (var x = .18; x < .82; x += .12) {
            path.quadraticBezierTo(w * (x + .06), h * (yy - .05), w * (x + .12), h * yy);
          }
          canvas.drawPath(path, wave);
        }
      case 'slemani':
        final grad = Paint()..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF2A1A4A), Color(0xFFC4502B)]).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        canvas.drawCircle(Offset(w * .24, h * .26), 10, Paint()..color = const Color(0xFFFFF3D6));
        final sil = Paint()..color = const Color(0xFF160C28);
        final hill = Path()..moveTo(0, h)..quadraticBezierTo(w * .5, h * .38, w, h)..close();
        canvas.drawPath(hill, sil);
        for (final (bx, bh) in [(.3, .3), (.44, .42), (.58, .34), (.68, .24)]) {
          canvas.drawRect(Rect.fromLTWH(w * bx, h * (1 - bh) - 6, w * .09, h * bh), sil);
          canvas.drawRect(Rect.fromLTWH(w * bx + 3, h * (1 - bh), 4, 5),
            Paint()..color = const Color(0xFFF2C230));
        }
      default: // gold
        final grad = Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFFF3D98B), Color(0xFFB8912A), Color(0xFFE8C766)]).createShader(Offset.zero & size);
        canvas.drawRect(Offset.zero & size, grad);
        final tp = TextPainter(text: const TextSpan(text: '👑', style: TextStyle(fontSize: 30)),
          textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));
    }
    // gloss
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 2),
      Paint()..color = Colors.white.withValues(alpha: .13));
  }
  @override bool shouldRepaint(covariant _ThemeArtPainter old) => old.theme != theme;
}

Color tableColor() => switch (Wallet.theme) {
  'jemedani' => const Color(0xFF2B2B2B), 'kilim' => const Color(0xFF5A2E1F),
  'citadel' => const Color(0xFF6B4A2B), 'newroz' => const Color(0xFF3A1408),
  'gold' => const Color(0xFF6E5510), _ => const Color(0xFF14532D),
};

// ---------- Shared AAA game chrome ----------
void gameSound() { SystemSound.play(SystemSoundType.click); HapticFeedback.selectionClick(); }
void gameThud() { SystemSound.play(SystemSoundType.alert); HapticFeedback.mediumImpact(); }

List<Color> feltColors() => switch (Wallet.theme) {
  'jemedani' => const [Color(0xFF3A3A3A), Color(0xFF171717)],
  'kilim' => const [Color(0xFF7A3B26), Color(0xFF3E1D12)],
  'citadel' => const [Color(0xFF8A5A2E), Color(0xFF4A2C14)],
  'newroz' => const [Color(0xFF5A1E08), Color(0xFF240B02)],
  'gold' => const [Color(0xFF8A6D14), Color(0xFF453500)],
  'jemedani_red' => const [Color(0xFF6E1423), Color(0xFF380A12)],
  'zagros' => const [Color(0xFF2E5A7A), Color(0xFF14304A)],
  'teahouse' => const [Color(0xFF6B4A1E), Color(0xFF33200A)],
  'pomegranate' => const [Color(0xFF7A1F38), Color(0xFF3A0A18)],
  'duhok' => const [Color(0xFF1B5A8A), Color(0xFF0A2E4A)],
  'slemani' => const [Color(0xFF3A2A5E), Color(0xFF1A1230)],
  _ => const [Color(0xFF177245), Color(0xFF0A3D24)],
};

class _FeltPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final line = Paint()..color = Colors.white.withValues(alpha: .045)..strokeWidth = 1.2;
    for (var x = -size.height; x < size.width; x += 34) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x + size.height, 0), Offset(x, size.height), line);
    }
    final c = Offset(size.width / 2, size.height / 2);
    final sun = Paint()..color = gold.withValues(alpha: .07)..strokeWidth = 4..strokeCap = StrokeCap.round;
    for (var i = 0; i < 21; i++) {
      final a = i * 2 * pi / 21;
      canvas.drawLine(c + Offset(cos(a), sin(a)) * 34, c + Offset(cos(a), sin(a)) * 92, sun);
    }
    canvas.drawCircle(c, 30, Paint()..color = gold.withValues(alpha: .06));
    // vignette
    canvas.drawRect(Offset.zero & size, Paint()..shader = RadialGradient(
      colors: [Colors.transparent, Colors.black.withValues(alpha: .28)]).createShader(Offset.zero & size));
  }
  @override bool shouldRepaint(covariant CustomPainter old) => false;
}

class TurnTimer extends StatefulWidget {
  final bool active; const TurnTimer({super.key, required this.active});
  @override State<TurnTimer> createState() => _TurnTimerState();
}
class _TurnTimerState extends State<TurnTimer> {
  int secs = 30; Timer? t;
  @override void initState() { super.initState(); _start(); }
  @override void didUpdateWidget(TurnTimer old) { super.didUpdateWidget(old); if (old.active != widget.active) { secs = 30; _start(); } }
  void _start() { t?.cancel(); if (!widget.active) return;
    t = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted && secs > 0) setState(() => secs--); }); }
  @override void dispose() { t?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) => SizedBox(width: 40, height: 40, child: Stack(alignment: Alignment.center, children: [
    CircularProgressIndicator(value: secs / 30, strokeWidth: 3.5,
      color: secs <= 8 ? Colors.redAccent : gold, backgroundColor: Colors.white24),
    Text('$secs', style: TextStyle(color: secs <= 8 ? Colors.redAccent : cream, fontSize: 13, fontWeight: FontWeight.bold)),
  ]));
}

Widget playerHeader({required String avatar, required String name, required String info,
    required bool active, Color accent = gold}) => AnimatedContainer(
  duration: const Duration(milliseconds: 350),
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
    gradient: LinearGradient(colors: [Colors.black.withValues(alpha: .42), Colors.black.withValues(alpha: .18)]),
    border: Border.all(color: active ? accent : Colors.white24, width: active ? 2 : 1),
    boxShadow: active ? [BoxShadow(color: accent.withValues(alpha: .45), blurRadius: 14)] : null),
  child: Row(children: [
    Container(width: 46, height: 46, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: const RadialGradient(colors: [Color(0xFFF3D98B), Color(0xFFC49A2B)]),
        border: Border.all(color: Colors.white70, width: 1.6),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 3))]),
      child: Text(avatar, style: const TextStyle(fontSize: 24))),
    const SizedBox(width: 10),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(name, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: cream, fontSize: 17, fontWeight: FontWeight.bold)),
      Text(info, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
        style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 13)),
    ])),
    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold.withValues(alpha: .6))),
      child: const Text('🍵 100', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 13))),
    const SizedBox(width: 8),
    TurnTimer(active: active),
  ]));

Widget goldBtn(String label, VoidCallback? onTap, {IconData? icon}) => Container(
  height: 50, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
    gradient: onTap == null ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFFF0D27A), Color(0xFFD4AF37), Color(0xFFB8912A)]),
    color: onTap == null ? Colors.white12 : null,
    border: Border.all(color: onTap == null ? Colors.white24 : const Color(0xFFFFE9A8)),
    boxShadow: onTap == null ? null : const [BoxShadow(color: Colors.black54, blurRadius: 9, offset: Offset(0, 4))]),
  child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(16),
    onTap: onTap == null ? null : () { gameSound(); onTap(); },
    child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
      child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 20, color: onTap == null ? Colors.white38 : const Color(0xFF2A1E05)), const SizedBox(width: 7)],
        Text(label, maxLines: 1, softWrap: false, style: TextStyle(
          color: onTap == null ? Colors.white38 : const Color(0xFF2A1E05), fontSize: 16.5, fontWeight: FontWeight.bold)),
      ])))))));

Widget glassBtn(String label, VoidCallback? onTap, {IconData? icon}) => Container(
  height: 50, decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
    color: Colors.white.withValues(alpha: onTap == null ? .04 : .1),
    border: Border.all(color: Colors.white.withValues(alpha: onTap == null ? .15 : .32))),
  child: Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(16),
    onTap: onTap == null ? null : () { gameSound(); onTap(); },
    child: Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
      child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 19, color: const Color(0xFF9FE8DC)), const SizedBox(width: 6)],
        Text(label, maxLines: 1, softWrap: false,
          style: const TextStyle(color: Color(0xFFCFF7EF), fontSize: 15.5, fontWeight: FontWeight.bold)),
      ])))))));

// Glossy ivory die with real pips.
Widget dieWidget(int n, {double size = 46}) => Container(width: size, height: size,
  decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * .22),
    gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Colors.white, Color(0xFFFFF3D6), Color(0xFFE8D9B0)]),
    border: Border.all(color: const Color(0xFFB8A26A)),
    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 7, offset: Offset(0, 4))]),
  child: CustomPaint(painter: _PipsPainter(n, const Color(0xFF263238))));

class _PipsPainter extends CustomPainter {
  final int n; final Color color; const _PipsPainter(this.n, this.color);
  @override void paint(Canvas canvas, Size size) {
    final offs = switch (n) {
      1 => [Offset.zero],
      2 => [const Offset(-1, -1), const Offset(1, 1)],
      3 => [const Offset(-1, -1), Offset.zero, const Offset(1, 1)],
      4 => [const Offset(-1, -1), const Offset(1, -1), const Offset(-1, 1), const Offset(1, 1)],
      5 => [const Offset(-1, -1), const Offset(1, -1), Offset.zero, const Offset(-1, 1), const Offset(1, 1)],
      6 => [const Offset(-1, -1), const Offset(1, -1), const Offset(-1, 0), const Offset(1, 0), const Offset(-1, 1), const Offset(1, 1)],
      _ => const <Offset>[],
    };
    final c = Offset(size.width / 2, size.height / 2);
    final step = size.shortestSide * .27, r = size.shortestSide * .095;
    for (final o in offs) {
      canvas.drawCircle(c + o * step + const Offset(0, 1), r, Paint()..color = Colors.black26);
      canvas.drawCircle(c + o * step, r, Paint()..shader = RadialGradient(
        colors: [Color.lerp(color, Colors.white, .35)!, color])
        .createShader(Rect.fromCircle(center: c + o * step, radius: r)));
    }
  }
  @override bool shouldRepaint(covariant _PipsPainter old) => old.n != n || old.color != color;
}

class GameScaffold extends StatelessWidget {
  final String title; final Widget body;
  const GameScaffold({super.key, required this.title, required this.body});
  void _sheet(BuildContext context, bool gifts) {
    gameSound();
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF0A332F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => dirWrap(Padding(padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(gifts ? S.t('دیاری بنێرە 🎁','أرسل هدية 🎁','Send a gift 🎁')
                     : S.t('گفتوگۆ 💬','المحادثة 💬','Chat 💬'),
            style: const TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          if (gifts) Wrap(spacing: 10, runSpacing: 10, children: [
            for (final g in [('🍵','چای گەرم',10),('☕','قاوەی قەزوان',25),('🌼','گوڵە نێرگز',50),
                             ('🧣','جەمەدانی',100),('🗡️','خەنجەری زێڕین',250),('🔥','مەشخەڵی نەورۆز',500)])
              ActionChip(avatar: Text(g.$1), label: Text('${g.$2} • 🍵${g.$3}'),
                onPressed: () async {
                  if (Wallet.cups < g.$3) return;
                  Wallet.cups -= g.$3; await Wallet.save(); gameThud();
                  if (ctx.mounted) { Navigator.pop(ctx); }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${g.$1} ${g.$2} ✓')));
                  }
                }),
          ]) else Wrap(spacing: 10, runSpacing: 10, children: [
            for (final m in ['👏 دەست خۆش!','🍵 چایەک بخۆرەوە','😄 یارییەکی خۆشە','🤔 بیر بکەرەوە','🏆 من دەبەمەوە!','👋 سڵاو'])
              ActionChip(label: Text(m), onPressed: () {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
              }),
          ]),
        ]))));
  }
  Widget _fab(BuildContext context, IconData icon, bool gifts) => Container(
    width: 46, height: 46, decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF14524A), Color(0xFF082E2B)]),
      border: Border.all(color: gold.withValues(alpha: .75), width: 1.4),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 8, offset: Offset(0, 4))]),
    child: Material(color: Colors.transparent, child: InkWell(customBorder: const CircleBorder(),
      onTap: () => _sheet(context, gifts),
      child: Icon(icon, color: gold, size: 22))));
  @override Widget build(BuildContext context) => dirWrap(Scaffold(
    appBar: AppBar(title: Text(title, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold)),
      backgroundColor: const Color(0xFF062B29), foregroundColor: cream, elevation: 0),
    body: Container(decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF0A3D38), Color(0xFF041E1C)])),
      child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
        child: Stack(children: [
          // wooden table frame
          Container(padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF9A6428), Color(0xFF5A3A14), Color(0xFF7A4A21), Color(0xFF3E2708)]),
              border: Border.all(color: gold.withValues(alpha: .8), width: 1.6),
              boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 18, offset: Offset(0, 9))]),
            child: Container(padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(21),
                gradient: RadialGradient(center: const Alignment(0, -.25), radius: 1.25, colors: feltColors()),
                border: Border.all(color: Colors.black.withValues(alpha: .55), width: 2)),
              child: Stack(children: [
                Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _FeltPainter()))),
                body,
              ]))),
          // collapsed chat / gift buttons
          PositionedDirectional(end: 2, top: 118, child: Column(children: [
            _fab(context, Icons.chat_bubble, false),
            const SizedBox(height: 10),
            _fab(context, Icons.card_giftcard, true),
          ])),
        ])))),
  ));
}

Future<void> endGame(BuildContext context, bool won, String msg) async {
  await showDialog<void>(context: context, barrierDismissible: false, builder: (_) => AlertDialog(
    title: Text(won ? S.t('پیرۆزە! بردتەوە 🏆','مبروك! فزت 🏆','You win! 🏆') : S.t('دۆڕایت','خسرت','You lose')),
    content: Text('$msg\n${won ? S.t('+٩٠ پیاڵە (کۆکراوە ١٠٠، بڕینی دیوەخان ١٠٪)','+٩٠ كوبًا','+90 cups (pot 100, 10% cut)') : ''}'),
    actions: [FilledButton(onPressed: () { Navigator.pop(context); Navigator.pop(context, won); }, child: Text(S.t('باشە','حسنًا','OK')))],
  ));
}

// ---------- Dominoes ----------
class Dom { final int a, b; const Dom(this.a, this.b); int get pips => a + b; }
class DominoPage extends StatefulWidget { const DominoPage({super.key}); @override State<DominoPage> createState() => _DomState(); }
class _DomState extends State<DominoPage> {
  final rnd = Random();
  List<Dom> hand = [], ai = [], yard = [], chain = [];
  bool myTurn = true, over = false;
  String msg = '';
  Dom? selected;
  @override void initState() { super.initState(); _deal(); }
  void _deal() {
    final all = [for (var i = 0; i <= 6; i++) for (var j = i; j <= 6; j++) Dom(i, j)]..shuffle(rnd);
    hand = all.sublist(0, 7); ai = all.sublist(7, 14); yard = all.sublist(14);
    // highest double starts; simplify: player starts with highest double if held
    Dom? best;
    for (final d in [...hand, ...ai]) { if (d.a == d.b && (best == null || d.a > best.a)) best = d; }
    if (best != null) {
      if (hand.contains(best)) { hand.remove(best); myTurn = false; } else { ai.remove(best); myTurn = true; }
      chain = [best];
    } else { chain = [yard.removeLast()]; myTurn = true; }
    msg = myTurn ? S.t('نۆرەی تۆیە','دورك','Your turn') : S.t('کۆمپیوتەر دەستپێدەکات','الكمبيوتر يبدأ','Computer starts');
    if (!myTurn) Timer(const Duration(milliseconds: 700), _aiTurn);
  }
  int get left => chain.first.a;
  int get right => chain.last.b;
  bool playable(Dom d) => d.a == left || d.b == left || d.a == right || d.b == right;
  void _place(List<Dom> h, Dom d, bool atLeft) {
    h.remove(d);
    if (atLeft) { chain.insert(0, d.b == left ? d : Dom(d.b, d.a)); }
    else { chain.add(d.a == right ? d : Dom(d.b, d.a)); }
  }
  void _afterPlace() {
    selected = null; myTurn = false;
    msg = S.t('نۆرەی کۆمپیوتەرە','دور الكمبيوتر','Computer turn');
    if (hand.isEmpty) { over = true; if (mounted) { endGame(context, true, S.t('هەموو پولەکانت تەواو کرد','أنهيت كل قطعك','You played all your tiles')); } return; }
    Timer(const Duration(milliseconds: 850), _aiTurn);
  }
  void _tap(Dom d) {
    if (!myTurn || over || !playable(d)) return;
    gameSound();
    final canL = d.a == left || d.b == left, canR = d.a == right || d.b == right;
    if (canL && canR && left != right) {
      setState(() { selected = selected == d ? null : d;
        msg = S.t('سەرێکی زێڕین هەڵبژێرە','اختر طرفًا ذهبيًا','Tap a glowing end'); });
      return;
    }
    setState(() => _place(hand, d, canL && !canR));
    gameThud(); _afterPlace();
  }
  void _drop(Dom d, bool atLeft) {
    if (!myTurn || over) return;
    final ok = atLeft ? (d.a == left || d.b == left) : (d.a == right || d.b == right);
    if (!ok) { setState(() => msg = S.t('ئەو سەرە ناگونجێت','هذا الطرف لا يناسب','That end does not match')); return; }
    setState(() => _place(hand, d, atLeft));
    gameThud(); _afterPlace();
  }
  void _draw() {
    if (!myTurn || over) return;
    if (hand.any(playable)) { setState(() => msg = S.t('پولێکی گونجاوت هەیە، دایبنێ','لديك قطعة مناسبة','You have a playable tile')); return; }
    gameSound();
    setState(() {
      if (yard.isNotEmpty) { hand.add(yard.removeLast()); msg = S.t('لە بازاڕ هەڵتگرت','سحبت من السوق','Drew from boneyard'); }
      else { myTurn = false; msg = S.t('بازاڕ تەواوە، نۆرە دەڕوات','السوق فارغ','Boneyard empty, pass'); Timer(const Duration(milliseconds: 800), _aiTurn); _checkBlocked(); }
    });
  }
  void _checkBlocked() {
    if (over) return;
    final anyMove = hand.any(playable) || ai.any(playable) || yard.isNotEmpty;
    if (!anyMove) {
      over = true;
      final mine = hand.fold(0, (s, d) => s + d.pips), theirs = ai.fold(0, (s, d) => s + d.pips);
      if (mounted) endGame(context, mine < theirs, '${S.t('یاری داخرا','أُغلقت اللعبة','Blocked')} — ${S.t('تۆ','أنت','You')} $mine • AI $theirs');
    }
  }
  void _aiTurn() {
    if (!mounted || over) return;
    setState(() {
      var moves = ai.where(playable).toList();
      while (moves.isEmpty && yard.isNotEmpty) { ai.add(yard.removeLast()); moves = ai.where(playable).toList(); }
      if (moves.isNotEmpty) {
        moves.sort((x, y) => y.pips.compareTo(x.pips));
        final d = moves.first;
        _place(ai, d, !(d.a == right || d.b == right));
        msg = S.t('نۆرەی تۆیە','دورك','Your turn');
      } else { msg = S.t('کۆمپیوتەر ناتوانێت، نۆرەی تۆیە','الكمبيوتر لا يستطيع','Computer passes'); }
      myTurn = true;
    });
    if (ai.isEmpty) { over = true; endGame(context, false, S.t('کۆمپیوتەر هەموو پولەکانی تەواو کرد','الكمبيوتر أنهى قطعه','Computer played all tiles')); return; }
    _checkBlocked();
  }
  // Ivory glossy domino with real pips. Horizontal for chain, vertical in hand.
  Widget _tile(Dom d, {bool small = false, bool glow = false, bool vertical = false, bool dim = false}) {
    final w = vertical ? (small ? 34.0 : 46.0) : (small ? 52.0 : 68.0);
    final h = vertical ? (small ? 52.0 : 72.0) : (small ? 30.0 : 38.0);
    Widget half(int n) => Expanded(child: CustomPaint(painter: _PipsPainter(n,
      n == 0 ? Colors.transparent : const Color(0xFF263238))));
    return AnimatedContainer(duration: const Duration(milliseconds: 220),
      width: w, height: h, margin: const EdgeInsets.all(2.5),
      transform: Matrix4.translationValues(0, glow ? -7 : 0, 0),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: dim ? const [Color(0xFFD8CFB8), Color(0xFFB8AC8E)]
                      : const [Colors.white, Color(0xFFFFF6DE), Color(0xFFE9D9AE)]),
        border: Border.all(color: glow ? gold : const Color(0xFF9A8A5E), width: glow ? 3 : 1.2),
        boxShadow: [BoxShadow(color: glow ? gold.withValues(alpha: .75) : Colors.black54,
          blurRadius: glow ? 16 : 6, offset: const Offset(0, 4))]),
      child: vertical
        ? Column(children: [half(d.a),
            Container(height: 2, margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: const BoxDecoration(gradient: LinearGradient(
                colors: [Colors.transparent, gold, Colors.transparent]))),
            half(d.b)])
        : Row(children: [half(d.a),
            Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 5),
              decoration: const BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Colors.transparent, gold, Colors.transparent]))),
            half(d.b)]));
  }

  Widget _faceDown({double w = 26, double h = 40}) => Container(width: w, height: h,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(5),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF14524A), Color(0xFF082E2B)]),
      border: Border.all(color: gold.withValues(alpha: .85), width: 1.2),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 3))]),
    child: Center(child: Text('🍵', style: TextStyle(fontSize: w * .55))));

  Widget _endTarget(bool atLeft) {
    final value = atLeft ? left : right;
    final sel = selected;
    final canUse = myTurn && sel != null &&
      (atLeft ? (sel.a == left || sel.b == left) : (sel.a == right || sel.b == right));
    return DragTarget<Dom>(
      onWillAcceptWithDetails: (d) => myTurn &&
        (atLeft ? (d.data.a == left || d.data.b == left) : (d.data.a == right || d.data.b == right)),
      onAcceptWithDetails: (d) => _drop(d.data, atLeft),
      builder: (context, cand, _) {
        final hot = cand.isNotEmpty || canUse;
        return GestureDetector(onTap: sel == null ? null : () => _drop(sel, atLeft),
          child: AnimatedContainer(duration: const Duration(milliseconds: 250),
            width: 58, height: 58, alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: hot ? gold.withValues(alpha: .9) : Colors.black.withValues(alpha: .3),
              border: Border.all(color: hot ? Colors.white : gold.withValues(alpha: .65), width: hot ? 3 : 1.6),
              boxShadow: hot ? [BoxShadow(color: gold.withValues(alpha: .8), blurRadius: 18)] : null),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('$value', style: TextStyle(fontSize: 21, height: 1, fontWeight: FontWeight.bold,
                color: hot ? const Color(0xFF2A1E05) : gold)),
              Text(atLeft ? S.t('چەپ','يسار','LEFT') : S.t('ڕاست','يمين','RIGHT'),
                style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold,
                  color: hot ? const Color(0xFF2A1E05) : Colors.white70)),
            ])));
      });
  }

  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('دۆمینە بەرامبەر کۆمپیوتەر','الدومينو ضد الكمبيوتر','Dominoes vs Computer'),
    body: Column(children: [
      playerHeader(avatar: '🤖', name: S.t('کۆمپیوتەر','الكمبيوتر','Computer'),
        info: '${ai.length} ${S.t('پول','قطعة','tiles')} • ${S.t('بازاڕ','السوق','Boneyard')}: ${yard.length}',
        active: !myTurn),
      const SizedBox(height: 7),
      // opponent face-down hand
      SizedBox(height: 44, child: FittedBox(fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < ai.length; i++) _faceDown()]))),
      // chain in the centre, glowing ends
      Expanded(child: Row(children: [
        _endTarget(true),
        Expanded(child: Center(child: SingleChildScrollView(
          child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center,
            children: [for (final d in chain)
              _tile(d, small: chain.length > 10, vertical: d.a == d.b)])))),
        _endTarget(false),
      ])),
      Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gold.withValues(alpha: .45))),
        child: Text(msg, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: gold, fontSize: 16.5, fontWeight: FontWeight.bold))),
      const SizedBox(height: 9),
      playerHeader(avatar: '👑', name: S.t('تۆ','أنت','You'),
        info: '${hand.length} ${S.t('پول','قطعة','tiles')} • 🍵 ${Wallet.cups}',
        active: myTurn, accent: const Color(0xFF7CE8C3)),
      const SizedBox(height: 8),
      // wooden hand rack — drag a tile to an end, or tap it
      Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF8A5A28), Color(0xFF54340F)]),
          border: Border.all(color: gold.withValues(alpha: .65), width: 1.4),
          boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 6))]),
        child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 372,
          child: Wrap(alignment: WrapAlignment.center, children: [
          for (final d in hand)
            Draggable<Dom>(data: d, maxSimultaneousDrags: (myTurn && playable(d)) ? 1 : 0,
              feedback: Material(color: Colors.transparent,
                child: _tile(d, vertical: true, glow: true)),
              childWhenDragging: Opacity(opacity: .3, child: _tile(d, vertical: true, dim: true)),
              child: GestureDetector(onTap: () => _tap(d),
                child: _tile(d, vertical: true,
                  glow: myTurn && playable(d) && (selected == null || selected == d),
                  dim: myTurn && !playable(d)))),
          ])))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: goldBtn(
          yard.isEmpty ? S.t('نۆرە بڕۆ','مرّر الدور','Pass')
                       : '${S.t('لە بازاڕ هەڵبگرە','اسحب من السوق','Draw')} (${yard.length})',
          myTurn ? _draw : null, icon: Icons.layers)),
      ]),
    ]));
}

// ---------- Backgammon (1v1 vs AI) ----------
class BackgammonPage extends StatefulWidget { const BackgammonPage({super.key}); @override State<BackgammonPage> createState() => _BgState(); }
class _BgState extends State<BackgammonPage> {
  final rnd = Random();
  // + = player checkers, - = AI. Player moves 23->0, home 0-5. AI moves 0->23, home 18-23.
  List<int> pts = List.filled(24, 0);
  int barP = 0, barA = 0, offP = 0, offA = 0;
  List<int> dice = [];
  bool myTurn = true, over = false;
  String msg = '';
  @override void initState() { super.initState();
    pts[23] = 2; pts[12] = 5; pts[7] = 3; pts[5] = 5;
    pts[0] = -2; pts[11] = -5; pts[16] = -3; pts[18] = -5;
    msg = S.t('زارەکان هەڵبدە','ارمِ النرد','Roll the dice');
  }
  bool get _allHomeP => barP == 0 && pts.sublist(6).every((v) => v <= 0);
  bool get _allHomeA => barA == 0 && pts.sublist(0, 18).every((v) => v >= 0);
  // returns destination or -99 illegal, -1 bear off (player), 24 bear off (ai)
  int _dest(bool player, int from, int die) {
    if (player) {
      if (barP > 0 && from != 24) return -99;
      final to = from == 24 ? 24 - die : from - die;
      if (to < 0) return (_allHomeP && (from == die - 1 || pts.sublist(die).every((v) => v <= 0))) ? -1 : -99;
      return pts[to] >= -1 ? to : -99;
    } else {
      if (barA > 0 && from != -1) return -99;
      final to = from == -1 ? die - 1 : from + die;
      if (to > 23) return (_allHomeA && (from == 24 - die || pts.sublist(0, 24 - die).every((v) => v >= 0))) ? 24 : -99;
      return pts[to] <= 1 ? to : -99;
    }
  }
  List<(int, int)> _moves(bool player) {
    final res = <(int, int)>[];
    final froms = player ? [if (barP > 0) 24, for (var i = 0; i < 24; i++) if (pts[i] > 0) i]
                         : [if (barA > 0) -1, for (var i = 0; i < 24; i++) if (pts[i] < 0) i];
    for (final f in froms) { for (final d in dice.toSet()) { if (_dest(player, f, d) != -99) res.add((f, d)); } }
    return res;
  }
  void _apply(bool player, int from, int die) {
    final to = _dest(player, from, die);
    dice.remove(die);
    if (player) {
      if (from == 24) { barP--; } else { pts[from]--; }
      if (to == -1) { offP++; } else { if (pts[to] == -1) { pts[to] = 0; barA++; } pts[to]++; }
    } else {
      if (from == -1) { barA--; } else { pts[from]++; }
      if (to == 24) { offA++; } else { if (pts[to] == 1) { pts[to] = 0; barP++; } pts[to]--; }
    }
  }
  void _roll() {
    if (!myTurn || dice.isNotEmpty || over) return;
    gameThud();
    setState(() {
      final a = rnd.nextInt(6) + 1, b = rnd.nextInt(6) + 1;
      dice = a == b ? [a, a, a, a] : [a, b];
      msg = '🎲 $a - $b • ${S.t('پولێک هەڵبژێرە','اختر قطعة','Tap a checker')}';
      if (_moves(true).isEmpty) { msg = S.t('هیچ جووڵەیەک نییە','لا حركة','No moves'); dice = []; _endTurn(); }
    });
  }
  void _tapPoint(int i) {
    if (!myTurn || dice.isEmpty || over) return;
    final from = barP > 0 ? 24 : i;
    final options = dice.toSet().where((d) => _dest(true, from, d) != -99).toList()..sort();
    if (options.isEmpty) return;
    gameSound();
    setState(() { _apply(true, from, options.first); msg = '🎲 ${dice.join(' - ')}'; });
    if (offP >= 15) { over = true; endGame(context, true, S.t('هەموو پولەکانت دەرهێنا','أخرجت كل قطعك','You bore off all checkers')); return; }
    if (dice.isEmpty || _moves(true).isEmpty) { dice = []; _endTurn(); }
  }
  void _endTurn() {
    myTurn = false;
    Timer(const Duration(milliseconds: 700), () {
      if (!mounted || over) return;
      setState(() {
        final a = rnd.nextInt(6) + 1, b = rnd.nextInt(6) + 1;
        dice = a == b ? [a, a, a, a] : [a, b];
        msg = '🤖 🎲 $a - $b';
        var guard = 0;
        while (dice.isNotEmpty && guard++ < 8) {
          final ms = _moves(false);
          if (ms.isEmpty) break;
          // prefer hitting / bearing off
          ms.sort((x, y) {
            int score((int, int) m) { final to = _dest(false, m.$1, m.$2); return (to == 24 ? 3 : (to >= 0 && to < 24 && pts[to] == 1) ? 2 : 0); }
            return score(y).compareTo(score(x));
          });
          _apply(false, ms.first.$1, ms.first.$2);
        }
        dice = []; myTurn = true;
        msg = S.t('نۆرەی تۆیە — زارەکان هەڵبدە','دورك — ارمِ النرد','Your turn — roll');
      });
      if (offA >= 15) { over = true; endGame(context, false, S.t('کۆمپیوتەر هەموو پولەکانی دەرهێنا','الكمبيوتر أخرج كل قطعه','Computer bore off all')); }
    });
  }
  bool _movableFrom(int i) => myTurn && dice.isNotEmpty && barP == 0 && pts[i] > 0 &&
    dice.any((d) => _dest(true, i, d) != -99);

  Widget _checker(bool mine, {double size = 24, int? count}) => Container(
    width: size, height: size, margin: const EdgeInsets.symmetric(vertical: 1),
    decoration: BoxDecoration(shape: BoxShape.circle,
      gradient: RadialGradient(center: const Alignment(-.35, -.4), colors: mine
        ? const [Colors.white, Color(0xFFFFF0C8), Color(0xFFD9BE7A)]
        : const [Color(0xFF6B4A2B), Color(0xFF2A1A0C), Colors.black]),
      border: Border.all(color: gold, width: 1.5),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 3))]),
    child: Center(child: count != null
      ? Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,
          color: mine ? Colors.black87 : cream))
      : Container(width: size * .52, height: size * .52,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: gold.withValues(alpha: .75), width: 1.4)))));

  Widget _point(int i, double w, double h) {
    final v = pts[i], mine = v > 0, top = i >= 12;
    final glow = _movableFrom(i);
    final shown = min(v.abs(), 5);
    return GestureDetector(onTap: () => _tapPoint(i),
      child: Container(width: w, height: h,
        decoration: glow ? BoxDecoration(color: gold.withValues(alpha: .28),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: gold, width: 2)) : null,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _TrianglePainter(
            color: i.isEven ? const Color(0xFF8A3B22) : const Color(0xFFE8D3A8), down: top))),
          Align(alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
            child: Column(mainAxisSize: MainAxisSize.min,
              verticalDirection: top ? VerticalDirection.down : VerticalDirection.up,
              children: [
                for (var k = 0; k < shown; k++)
                  _checker(mine, size: min(w - 3, 27),
                    count: (k == shown - 1 && v.abs() > 5) ? v.abs() : null),
              ])),
        ])));
  }

  Widget _barTray(String label, int bar, int off, bool mine) => Container(
    width: 52, padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
      gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF7A4A21), Color(0xFF3E2708)]),
      border: Border.all(color: gold.withValues(alpha: .6))),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(label, maxLines: 1, softWrap: false,
        style: const TextStyle(color: cream, fontSize: 11.5, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      for (var k = 0; k < min(bar, 3); k++) _checker(mine, size: 24),
      if (bar == 0) const Text('—', style: TextStyle(color: Colors.white54)),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10),
          border: Border.all(color: gold.withValues(alpha: .55))),
        child: Text('🏠 $off/15', style: const TextStyle(color: gold, fontSize: 11.5, fontWeight: FontWeight.bold))),
    ]));

  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('تاوڵە بەرامبەر کۆمپیوتەر','الطاولة ضد الكمبيوتر','Backgammon vs Computer'),
    body: Column(children: [
      playerHeader(avatar: '🤖', name: S.t('کۆمپیوتەر','الكمبيوتر','Computer'),
        info: '${S.t('دەرهێنراو','المُخرج','Off')}: $offA/15 • Bar: $barA', active: !myTurn),
      const SizedBox(height: 10),
      // wooden board
      Expanded(child: Container(padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF9A6428), Color(0xFF54340F), Color(0xFF7A4A21)]),
          border: Border.all(color: gold.withValues(alpha: .8), width: 1.6),
          boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 14, offset: Offset(0, 7))]),
        child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFFF0DCB2), Color(0xFFE0C48E)]),
            border: Border.all(color: Colors.black45, width: 1.6)),
          child: LayoutBuilder(builder: (context, c) {
            final pw = (c.maxWidth - 58) / 12;
            final ph = (c.maxHeight - 34) / 2;
            return Row(children: [
              Expanded(child: Column(children: [
                Row(children: [for (var i = 12; i < 24; i++) _point(i, pw, ph)]),
                Container(height: 34, alignment: Alignment.center,
                  decoration: const BoxDecoration(gradient: LinearGradient(
                    colors: [Color(0xFF7A4A21), Color(0xFF54340F), Color(0xFF7A4A21)])),
                  child: dice.isEmpty
                    ? Text(myTurn ? S.t('زارەکان هەڵبدە 🎲','ارمِ النرد 🎲','Roll the dice 🎲')
                                  : S.t('کۆمپیوتەر یاری دەکات…','الكمبيوتر يلعب…','Computer playing…'),
                        style: const TextStyle(color: cream, fontWeight: FontWeight.bold, fontSize: 14))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        for (final d in dice.toSet()) ...[dieWidget(d, size: 30), const SizedBox(width: 8)],
                        if (dice.length == 4) Text('×4', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                      ])),
                Row(children: [for (var i = 11; i >= 0; i--) _point(i, pw, ph)]),
              ])),
              const SizedBox(width: 6),
              Column(children: [
                Expanded(child: _barTray('🤖 Bar', barA, offA, false)),
                const SizedBox(height: 6),
                Expanded(child: GestureDetector(onTap: barP > 0 ? () => _tapPoint(0) : null,
                  child: _barTray('${S.t('تۆ','أنت','You')} Bar', barP, offP, true))),
              ]),
            ]);
          })))),
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gold.withValues(alpha: .45))),
        child: Text(msg, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: gold, fontSize: 16, fontWeight: FontWeight.bold))),
      const SizedBox(height: 9),
      playerHeader(avatar: '👑', name: S.t('تۆ','أنت','You'),
        info: '${S.t('دەرهێنراو','المُخرج','Off')}: $offP/15 • Bar: $barP • 🍵 ${Wallet.cups}',
        active: myTurn, accent: const Color(0xFF7CE8C3)),
      const SizedBox(height: 10),
      goldBtn(S.t('زارەکان هەڵبدە','ارمِ النرد','Roll dice'),
        (myTurn && dice.isEmpty) ? _roll : null, icon: Icons.casino),
    ]));
}

class _TrianglePainter extends CustomPainter {
  final Color color; final bool down;
  const _TrianglePainter({required this.color, required this.down});
  @override void paint(Canvas canvas, Size size) {
    final path = down
      ? (Path()..moveTo(1, 0)..lineTo(size.width - 1, 0)..lineTo(size.width / 2, size.height * .92)..close())
      : (Path()..moveTo(1, size.height)..lineTo(size.width - 1, size.height)..lineTo(size.width / 2, size.height * .08)..close());
    canvas.drawPath(path, Paint()..shader = LinearGradient(
      begin: down ? Alignment.topCenter : Alignment.bottomCenter,
      end: down ? Alignment.bottomCenter : Alignment.topCenter,
      colors: [color, Color.lerp(color, Colors.black, .28)!]).createShader(Offset.zero & size));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke
      ..color = Colors.black.withValues(alpha: .3)..strokeWidth = 1);
  }
  @override bool shouldRepaint(covariant _TrianglePainter old) => old.color != color || old.down != down;
}

// ---------- Okey (Erbil, vs AI) ----------
class OkTile { final int color; final int num; final bool joker; const OkTile(this.color, this.num, {this.joker = false});
  @override bool operator ==(Object other) => other is OkTile && other.color == color && other.num == num && other.joker == joker;
  @override int get hashCode => Object.hash(color, num, joker);
}
class OkeyPage extends StatefulWidget { const OkeyPage({super.key}); @override State<OkeyPage> createState() => _OkState(); }
class _OkState extends State<OkeyPage> {
  final rnd = Random();
  List<OkTile> hand = [], ai = [], pile = [];
  OkTile? indicator, discardTop;
  bool myTurn = true, drew = false, over = false;
  String msg = '';
  static const colors = [Colors.red, Colors.blue, Colors.black, Color(0xFFB8860B)];
  @override void initState() { super.initState();
    final all = <OkTile>[
      for (var c = 0; c < 4; c++) for (var n = 1; n <= 13; n++) ...[OkTile(c, n), OkTile(c, n)],
      const OkTile(4, 0, joker: true), const OkTile(4, 0, joker: true),
    ]..shuffle(rnd);
    indicator = all.removeLast();
    hand = all.sublist(0, 15); ai = all.sublist(15, 29); pile = all.sublist(29);
    _sort();
    msg = S.t('تۆ دەستپێدەکەیت — پولێک فڕێ بدە','أنت تبدأ — ارمِ قطعة','You start — discard a tile');
  }
  OkTile get okeyTile => indicator!.joker ? const OkTile(0, 1)
    : OkTile(indicator!.color, indicator!.num == 13 ? 1 : indicator!.num + 1);
  bool _isWild(OkTile t) => t.joker || t == okeyTile;
  void _sort() => hand.sort((a, b) => a.color != b.color ? a.color.compareTo(b.color) : a.num.compareTo(b.num));
  bool _canWin(List<OkTile> tiles) {
    // 14 tiles: sets/runs of 3-4, wilds substitute; or 7 pairs
    final counts = <OkTile, int>{};
    for (final t in tiles) { counts[t] = (counts[t] ?? 0) + 1; }
    if (counts.values.every((v) => v == 2) && tiles.length == 14) return true;
    bool solve(List<OkTile> rest, int wilds) {
      if (rest.isEmpty) return wilds == 0;
      if (rest.length + wilds < 3) return false;
      final first = rest.first;
      // try set
      for (var size = 3; size <= 4; size++) {
        final same = rest.where((t) => t.num == first.num && t.color != first.color).toList();
        final seen = <int>{first.color};
        final take = <OkTile>[first];
        for (final t in same) { if (seen.add(t.color) && take.length < size) take.add(t); }
        final need = size - take.length;
        if (need <= wilds) {
          final next = [...rest]; for (final t in take) { next.remove(t); }
          if (solve(next, wilds - need)) return true;
        }
      }
      // try run
      for (var size = 3; size <= 5; size++) {
        if (first.num + size - 1 > 13) break;
        final take = <OkTile>[first]; var need = 0;
        for (var n = first.num + 1; n < first.num + size; n++) {
          final t = rest.where((x) => x.color == first.color && x.num == n).firstOrNull;
          if (t != null) { take.add(t); } else { need++; }
        }
        if (need <= wilds) {
          final next = [...rest]; for (final t in take) { next.remove(t); }
          if (solve(next, wilds - need)) return true;
        }
      }
      return false;
    }
    final wilds = tiles.where(_isWild).length;
    final rest = tiles.where((t) => !_isWild(t)).toList()
      ..sort((a, b) => a.num != b.num ? a.num.compareTo(b.num) : a.color.compareTo(b.color));
    return solve(rest, wilds);
  }
  void _draw({bool fromDiscard = false}) {
    if (!myTurn || drew || over) return;
    gameSound();
    setState(() {
      if (fromDiscard && discardTop != null) { hand.add(discardTop!); discardTop = null; }
      else if (pile.isNotEmpty) { hand.add(pile.removeLast()); }
      drew = true; _sort();
      msg = S.t('ئێستا پولێک فڕێ بدە','الآن ارمِ قطعة','Now discard a tile');
    });
  }
  void _discard(OkTile t) {
    if (!myTurn || over) return;
    if (hand.length == 14 && !drew) { setState(() => msg = S.t('سەرەتا لە کۆمەڵە هەڵبگرە','اسحب أولًا','Draw first')); return; }
    gameThud();
    setState(() { hand.remove(t); discardTop = t; myTurn = false; drew = false;
      msg = S.t('نۆرەی کۆمپیوتەرە','دور الكمبيوتر','Computer turn'); });
    if (hand.length == 13) return;
    Timer(const Duration(milliseconds: 900), _aiTurn);
  }
  void _declare() {
    if (hand.length != 14) return;
    if (_canWin(hand)) { over = true; endGame(context, true, S.t('ئۆکەی! دەستەکەت تەواوە','أوكي! يدك كاملة','Okey! Winning hand')); }
    else { setState(() => msg = S.t('دەستەکەت هێشتا تەواو نییە','يدك ليست كاملة بعد','Hand not complete yet')); }
  }
  void _aiTurn() {
    if (!mounted || over) return;
    setState(() {
      if (pile.isNotEmpty) ai.add(pile.removeLast());
      if (ai.length == 14 && _canWin(ai)) { over = true; endGame(context, false, S.t('کۆمپیوتەر ئۆکەی کرد','الكمبيوتر فاز','Computer declared Okey')); return; }
      ai.shuffle(rnd);
      final t = ai.firstWhere((x) => !_isWild(x), orElse: () => ai.first);
      ai.remove(t); discardTop = t;
      myTurn = true; drew = false;
      msg = S.t('نۆرەی تۆیە — لە کۆمەڵە یان فڕێدراو هەڵبگرە','دورك — اسحب','Your turn — draw');
      if (pile.isEmpty) { over = true; endGame(context, false, S.t('کۆمەڵە تەواو بوو','انتهت الكومة','Pile finished')); }
    });
  }
  Widget _tileW(OkTile t, {VoidCallback? onTap, bool big = false}) {
    final wild = _isWild(t);
    return GestureDetector(onTap: onTap,
      child: Container(width: big ? 48 : 42, height: big ? 64 : 54, margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(9),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFFFF6DE), Color(0xFFE9D9AE)]),
          border: Border.all(color: wild ? gold : const Color(0xFF9A8A5E), width: wild ? 3 : 1.2),
          boxShadow: [BoxShadow(color: wild ? gold.withValues(alpha: .7) : Colors.black54,
            blurRadius: wild ? 14 : 6, offset: const Offset(0, 4))]),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(t.joker ? '★' : '${t.num}',
            style: TextStyle(fontSize: big ? 22 : 19, height: 1.0, fontWeight: FontWeight.bold,
              color: t.joker ? const Color(0xFFB8912A) : colors[t.color % 4])),
          const SizedBox(height: 2),
          Container(width: big ? 10 : 8, height: big ? 10 : 8,
            decoration: BoxDecoration(shape: BoxShape.circle,
              color: t.joker ? gold : colors[t.color % 4],
              border: Border.all(color: Colors.black26))),
        ])));
  }

  Widget _faceDownOk() => Container(width: 24, height: 36, margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(5),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF1B4F7A), Color(0xFF0A2A44)]),
      border: Border.all(color: gold.withValues(alpha: .85), width: 1.2),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 4, offset: Offset(0, 3))]),
    child: const Center(child: Text('🍵', style: TextStyle(fontSize: 13))));

  Widget _centreSlot(String label, Widget child) => Column(mainAxisSize: MainAxisSize.min, children: [
    child, const SizedBox(height: 5),
    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(11),
        border: Border.all(color: gold.withValues(alpha: .5))),
      child: Text(label, style: const TextStyle(color: cream, fontSize: 12, fontWeight: FontWeight.bold))),
  ]);

  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('ئۆکەی هەولێر بەرامبەر کۆمپیوتەر','أوكي أربيل ضد الكمبيوتر','Okey Erbil vs Computer'),
    body: Column(children: [
      playerHeader(avatar: '🤖', name: S.t('کۆمپیوتەر','الكمبيوتر','Computer'),
        info: '${ai.length} ${S.t('پول','قطعة','tiles')} • ${S.t('کۆمەڵە','الكومة','Pile')}: ${pile.length}',
        active: !myTurn),
      const SizedBox(height: 4),
      SizedBox(height: 34, child: FittedBox(fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min,
          children: [for (var i = 0; i < ai.length; i++) _faceDownOk()]))),
      const Spacer(),
      // centre: indicator, okey, pile, discard (drag target)
      FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
        _centreSlot(S.t('نیشانە','المؤشر','Indicator'), _tileW(indicator!, big: true)),
        const SizedBox(width: 14),
        _centreSlot(S.t('ئۆکەی ★','أوكي ★','Okey ★'), _tileW(okeyTile, big: true)),
        const SizedBox(width: 14),
        _centreSlot('${S.t('کۆمەڵە','الكومة','Pile')} ${pile.length}',
          GestureDetector(onTap: (myTurn && !drew && hand.length == 14) ? () => _draw() : null,
            child: Stack(children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(offset: Offset(i * 3.0, -i * 3.0), child: _faceDownOkBig()),
            ]))),
        const SizedBox(width: 14),
        _centreSlot(S.t('فڕێدراو','المرمية','Discard'),
          DragTarget<OkTile>(
            onWillAcceptWithDetails: (_) => myTurn,
            onAcceptWithDetails: (d) => _discard(d.data),
            builder: (context, cand, _) => AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(13),
                color: cand.isNotEmpty ? gold.withValues(alpha: .55) : Colors.transparent,
                border: Border.all(color: cand.isNotEmpty ? Colors.white : gold.withValues(alpha: .55),
                  width: cand.isNotEmpty ? 2.6 : 1.4)),
              child: discardTop != null
                ? _tileW(discardTop!, big: true, onTap: () => _draw(fromDiscard: true))
                : SizedBox(width: 48, height: 64,
                    child: Center(child: Icon(Icons.arrow_downward,
                      color: Colors.white.withValues(alpha: .55), size: 26)))))),
      ])),
      const Spacer(),
      Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: gold.withValues(alpha: .45))),
        child: Text(msg, maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: gold, fontSize: 16, fontWeight: FontWeight.bold))),
      const SizedBox(height: 6),
      playerHeader(avatar: '👑', name: S.t('تۆ','أنت','You'),
        info: '${hand.length} ${S.t('پول','قطعة','tiles')} • 🍵 ${Wallet.cups}',
        active: myTurn, accent: const Color(0xFF7CE8C3)),
      const SizedBox(height: 5),
      // wooden rack, two rows — drag a tile to discard, or tap it
      Container(width: double.infinity, padding: const EdgeInsets.fromLTRB(6, 12, 6, 7),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF8A5A28), Color(0xFF54340F)]),
          border: Border.all(color: gold.withValues(alpha: .65), width: 1.4),
          boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 12, offset: Offset(0, 6))]),
        child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: 376,
          child: Wrap(alignment: WrapAlignment.center, children: [
          for (final t in hand)
            Draggable<OkTile>(data: t, maxSimultaneousDrags: myTurn ? 1 : 0,
              feedback: Material(color: Colors.transparent, child: _tileW(t, big: true)),
              childWhenDragging: Opacity(opacity: .3, child: _tileW(t)),
              child: _tileW(t, onTap: () => _discard(t))),
          ])))),
      const SizedBox(height: 7),
      Row(children: [
        Expanded(child: goldBtn(S.t('لە کۆمەڵە هەڵبگرە','اسحب من الكومة','Draw'),
          (myTurn && !drew && hand.length == 14) ? () => _draw() : null, icon: Icons.layers)),
        const SizedBox(width: 8),
        Expanded(child: glassBtn(S.t('ڕیز بکە','رتّب','Sort'),
          () => setState(_sort), icon: Icons.sort)),
        const SizedBox(width: 8),
        Expanded(child: goldBtn(S.t('ئۆکەی!','أوكي!','Okey!'),
          hand.length == 14 ? _declare : null, icon: Icons.emoji_events)),
      ]),
    ]));

  Widget _faceDownOkBig() => Container(width: 48, height: 64,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(9),
      gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF1B4F7A), Color(0xFF0A2A44)]),
      border: Border.all(color: gold, width: 1.6),
      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 7, offset: Offset(0, 4))]),
    child: const Center(child: Text('🍵', style: TextStyle(fontSize: 26))));
}

// ---------- Ludo (1v1 vs AI) ----------
class LudoPage extends StatefulWidget { const LudoPage({super.key}); @override State<LudoPage> createState() => _LudoState(); }
class _LudoState extends State<LudoPage> {
  final rnd = Random();
  // progress: -1 yard, 0..50 track, 51..55 home column, 56 finished. Player start 0, AI start 26.
  List<int> mine = [-1, -1, -1, -1], ai = [-1, -1, -1, -1];
  int die = 0; bool myTurn = true, over = false, rolled = false;
  String msg = '';
  static const safe = {0, 8, 13, 21, 26, 34, 39, 47};
  @override void initState() { super.initState(); msg = S.t('زارەکە هەڵبدە — ٦ بۆ دەرچوون','ارمِ النرد — ٦ للخروج','Roll — 6 to exit'); }
  int _abs(bool player, int prog) => ((player ? 0 : 26) + prog) % 52;
  List<int> _movable(List<int> pawns, int d) => [
    for (var i = 0; i < 4; i++)
      if ((pawns[i] == -1 && d == 6) || (pawns[i] >= 0 && pawns[i] + d <= 56)) i];
  bool _move(bool player, int idx, int d) {
    final pawns = player ? mine : ai, other = player ? ai : mine;
    if (pawns[idx] == -1) { pawns[idx] = 0; }
    else { pawns[idx] += d; }
    var captured = false;
    if (pawns[idx] <= 50) {
      final a = _abs(player, pawns[idx]);
      if (!safe.contains(a)) {
        for (var i = 0; i < 4; i++) {
          if (other[i] >= 0 && other[i] <= 50 && _abs(!player, other[i]) == a) { other[i] = -1; captured = true; }
        }
      }
    }
    return captured || d == 6 || pawns[idx] == 56;
  }
  void _roll() {
    if (!myTurn || rolled || over) return;
    gameThud();
    setState(() {
      die = rnd.nextInt(6) + 1; rolled = true;
      msg = '🎲 $die';
      if (_movable(mine, die).isEmpty) {
        msg = '🎲 $die — ${S.t('هیچ جووڵەیەک نییە','لا حركة','No move')}';
        rolled = false; myTurn = false;
        Timer(const Duration(milliseconds: 900), _aiTurn);
      }
    });
  }
  void _tapPawn(int i) {
    if (!myTurn || !rolled || over || !_movable(mine, die).contains(i)) return;
    gameSound();
    late bool bonus;
    setState(() { bonus = _move(true, i, die); rolled = false; });
    if (mine.every((p) => p == 56)) { over = true; endGame(context, true, S.t('هەموو پولەکانت گەیشتنە ماڵەوە','وصلت كل قطعك','All pawns home')); return; }
    if (bonus) { setState(() => msg = S.t('دیسان هەڵبدە!','ارمِ مجددًا!','Roll again!')); }
    else { myTurn = false; Timer(const Duration(milliseconds: 900), _aiTurn); }
  }
  void _aiTurn() {
    if (!mounted || over) return;
    var again = true; var guard = 0;
    while (again && guard++ < 6) {
      final d = rnd.nextInt(6) + 1;
      final ms = _movable(ai, d);
      if (ms.isEmpty) { again = false; break; }
      ms.sort((x, y) => ai[y].compareTo(ai[x]));
      again = _move(false, ms.first, d);
      if (ai.every((p) => p == 56)) break;
    }
    setState(() { myTurn = true; msg = S.t('نۆرەی تۆیە — زارەکە هەڵبدە','دورك — ارمِ النرد','Your turn — roll'); });
    if (ai.every((p) => p == 56)) { over = true; endGame(context, false, S.t('کۆمپیوتەر بردەوە','الكمبيوتر فاز','Computer wins')); }
  }
  // 52-cell track, (row, col) on a 15x15 board. Player start index 0, AI 26.
  static const track = <(int, int)>[
    (6,1),(6,2),(6,3),(6,4),(6,5),(5,6),(4,6),(3,6),(2,6),(1,6),(0,6),(0,7),(0,8),
    (1,8),(2,8),(3,8),(4,8),(5,8),(6,9),(6,10),(6,11),(6,12),(6,13),(6,14),(7,14),(8,14),
    (8,13),(8,12),(8,11),(8,10),(8,9),(9,8),(10,8),(11,8),(12,8),(13,8),(14,8),(14,7),(14,6),
    (13,6),(12,6),(11,6),(10,6),(9,6),(8,5),(8,4),(8,3),(8,2),(8,1),(8,0),(7,0),(6,0),
  ];
  (double, double) _cellOf(bool player, int idx, int prog) {
    // returns (row, col) in cell units, fractional for yard/centre slots
    if (prog == -1) {
      final base = player ? (10.5, 1.5) : (1.5, 10.5);
      return (base.$1 + (idx ~/ 2) * 3, base.$2 + (idx % 2) * 3);
    }
    if (prog == 56) return (7 + (idx % 2) * .0 + (player ? -.6 : .6), 7 + (idx ~/ 2 - .5) * 1.2);
    if (prog >= 51) {
      final k = prog - 51;
      return player ? (7, 1.0 + k) : (7, 13.0 - k);
    }
    final c = track[_abs(player, prog)];
    return (c.$1.toDouble(), c.$2.toDouble());
  }

  Widget _pawnPin(Color c, {VoidCallback? onTap, bool glow = false, double size = 30}) =>
    GestureDetector(onTap: onTap, child: AnimatedContainer(
      duration: const Duration(milliseconds: 250), width: size, height: size,
      transform: Matrix4.translationValues(0, glow ? -5 : 0, 0),
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: RadialGradient(center: const Alignment(-.35, -.45),
          colors: [Color.lerp(c, Colors.white, .55)!, c, Color.lerp(c, Colors.black, .35)!]),
        border: Border.all(color: glow ? gold : Colors.white, width: glow ? 3.2 : 2),
        boxShadow: [BoxShadow(color: glow ? gold.withValues(alpha: .85) : Colors.black54,
          blurRadius: glow ? 16 : 6, offset: const Offset(0, 4))]),
      child: Center(child: Container(width: size * .42, height: size * .42,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .92),
          border: Border.all(color: Color.lerp(c, Colors.black, .25)!, width: 1.4)),
        child: Center(child: Text('★', style: TextStyle(fontSize: size * .3,
          color: c, fontWeight: FontWeight.bold)))))));

  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('لودۆ بەرامبەر کۆمپیوتەر','لودو ضد الكمبيوتر','Ludo vs Computer'),
    body: Column(children: [
      playerHeader(avatar: '🤖', name: '${S.t('کۆمپیوتەر','الكمبيوتر','Computer')} (${S.t('شین','أزرق','Blue')})',
        info: '${ai.where((p) => p == 56).length}/4 🏠', active: !myTurn,
        accent: const Color(0xFF64B5F6)),
      const SizedBox(height: 10),
      Expanded(child: Center(child: AspectRatio(aspectRatio: 1,
        child: Container(padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF9A6428), Color(0xFF54340F), Color(0xFF7A4A21)]),
            border: Border.all(color: gold.withValues(alpha: .85), width: 1.6),
            boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 16, offset: Offset(0, 8))]),
          child: ClipRRect(borderRadius: BorderRadius.circular(16),
            child: LayoutBuilder(builder: (context, c) {
              final cell = c.maxWidth / 15;
              Widget pawnAt(bool player, int idx) {
                final pos = _cellOf(player, idx, player ? mine[idx] : ai[idx]);
                final glow = player && myTurn && rolled && _movable(mine, die).contains(idx);
                final size = cell * 1.02;
                return AnimatedPositioned(duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  left: pos.$2 * cell + (cell - size) / 2,
                  top: pos.$1 * cell + (cell - size) / 2,
                  child: _pawnPin(player ? const Color(0xFFC62828) : const Color(0xFF1565C0),
                    size: size, glow: glow,
                    onTap: player ? () => _tapPawn(idx) : null));
              }
              return Stack(children: [
                Positioned.fill(child: CustomPaint(painter: _LudoBoardPainter())),
                for (var i = 0; i < 4; i++) pawnAt(false, i),
                for (var i = 0; i < 4; i++) pawnAt(true, i),
              ]);
            })))))),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        if (die > 0) dieWidget(die, size: 52) else dieWidget(6, size: 52),
        const SizedBox(width: 14),
        Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: gold.withValues(alpha: .45))),
          child: Text(msg, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: gold, fontSize: 15.5, fontWeight: FontWeight.bold)))),
      ]),
      const SizedBox(height: 9),
      playerHeader(avatar: '👑', name: '${S.t('تۆ','أنت','You')} (${S.t('سوور','أحمر','Red')})',
        info: '${mine.where((p) => p == 56).length}/4 🏠 • 🍵 ${Wallet.cups}',
        active: myTurn, accent: const Color(0xFFEF9A9A)),
      const SizedBox(height: 10),
      goldBtn(S.t('زارەکە هەڵبدە','ارمِ النرد','Roll dice'),
        (myTurn && !rolled) ? _roll : null, icon: Icons.casino),
      const SizedBox(height: 6),
      Text(S.t('پولێکی زێڕین هەڵبژێرە بۆ جووڵە • ★ خانەی ئارامە','اختر قطعة ذهبية للتحرك','Tap a glowing pawn • ★ safe cell'),
        style: TextStyle(color: Colors.white.withValues(alpha: .75), fontSize: 12)),
    ]));
}

class _LudoBoardPainter extends CustomPainter {
  @override void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    Rect r(int row, int col) => Rect.fromLTWH(col * cell, row * cell, cell, cell);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFF8E7));
    const red = Color(0xFFC62828), blue = Color(0xFF1565C0),
          green = Color(0xFF2E9E5B), yellow = Color(0xFFF2C230);
    // home yards
    void yard(int row, int col, Color c) {
      final rect = Rect.fromLTWH(col * cell, row * cell, cell * 6, cell * 6);
      canvas.drawRect(rect, Paint()..shader = LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color.lerp(c, Colors.white, .25)!, c, Color.lerp(c, Colors.black, .2)!])
        .createShader(rect));
      final inner = rect.deflate(cell * .85);
      canvas.drawRRect(RRect.fromRectAndRadius(inner, Radius.circular(cell * .7)),
        Paint()..color = const Color(0xFFFFF8E7));
      for (final (dr, dc) in [(1.5, 1.5), (1.5, 4.5), (4.5, 1.5), (4.5, 4.5)]) {
        final ctr = Offset((col + dc) * cell, (row + dr) * cell);
        canvas.drawCircle(ctr, cell * .62, Paint()..color = Colors.white);
        canvas.drawCircle(ctr, cell * .62, Paint()..style = PaintingStyle.stroke
          ..color = c..strokeWidth = 2.4);
      }
    }
    yard(0, 0, green); yard(0, 9, blue); yard(9, 0, red); yard(9, 9, yellow);
    // track cells
    final grid = Paint()..style = PaintingStyle.stroke
      ..color = Colors.black.withValues(alpha: .35)..strokeWidth = 1;
    for (var row = 0; row < 15; row++) {
      for (var col = 0; col < 15; col++) {
        final inArm = (row < 6 || row > 8) ? (col >= 6 && col <= 8) : true;
        if (!inArm) continue;
        var fill = Colors.white;
        if (row == 7 && col >= 1 && col <= 5) { fill = red; }
        if (row == 7 && col >= 9 && col <= 13) { fill = blue; }
        if (col == 7 && row >= 1 && row <= 5) { fill = green; }
        if (col == 7 && row >= 9 && row <= 13) { fill = yellow; }
        if (row == 6 && col == 1) { fill = red; }
        if (row == 8 && col == 13) { fill = blue; }
        if (row == 1 && col == 8) { fill = green; }
        if (row == 13 && col == 6) { fill = yellow; }
        canvas.drawRect(r(row, col), Paint()..color = fill);
        canvas.drawRect(r(row, col), grid);
      }
    }
    // safe stars
    for (final (row, col) in [(6,1),(2,6),(1,8),(6,12),(8,13),(12,8),(13,6),(8,2)]) {
      final tp = TextPainter(text: TextSpan(text: '★',
          style: TextStyle(color: Colors.black.withValues(alpha: .55), fontSize: cell * .72)),
        textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(col * cell + (cell - tp.width) / 2, row * cell + (cell - tp.height) / 2));
    }
    // centre triangles
    final c = Offset(size.width / 2, size.height / 2), half = cell * 1.5;
    final corners = [Offset(c.dx - half, c.dy - half), Offset(c.dx + half, c.dy - half),
                     Offset(c.dx + half, c.dy + half), Offset(c.dx - half, c.dy + half)];
    final cols = [green, blue, yellow, red];
    for (var i = 0; i < 4; i++) {
      final tri = Path()..moveTo(c.dx, c.dy)..lineTo(corners[i].dx, corners[i].dy)
        ..lineTo(corners[(i + 1) % 4].dx, corners[(i + 1) % 4].dy)..close();
      canvas.drawPath(tri, Paint()..color = cols[i]);
      canvas.drawPath(tri, Paint()..style = PaintingStyle.stroke..color = Colors.white..strokeWidth = 1.6);
    }
    final tp = TextPainter(text: TextSpan(text: '★',
        style: TextStyle(color: Colors.white, fontSize: cell * 1.05, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
    // gloss
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height / 2),
      Paint()..color = Colors.white.withValues(alpha: .08));
  }
  @override bool shouldRepaint(covariant CustomPainter old) => false;
}
