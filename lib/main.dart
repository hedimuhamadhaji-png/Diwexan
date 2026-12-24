import 'dart:async';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final themes = [('flag','ئاڵای کوردستان',0),('jemedani','جەمەدانی ڕەش و سپی',300),
      ('kilim','نەخشی فەرشی کوردی',350),('citadel','قەڵای هەولێر',400),
      ('newroz','ئاگری نەورۆز',500),('gold','زێڕینی پاشایی',600)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionTitle(S.t('دیزاینی مێز','تصميم الطاولة','Table design')),
      const SizedBox(height: 12),
      SizedBox(height: 118, child: ListView.separated(scrollDirection: Axis.horizontal,
        itemCount: themes.length, separatorBuilder: (_, _) => const SizedBox(width: 12),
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
            child: Container(width: 132, padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
                color: Colors.white.withValues(alpha: .06),
                border: Border.all(color: selected ? gold : Colors.white.withValues(alpha: .18), width: selected ? 2.2 : 1),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4))]),
              child: Column(children: [
                Expanded(child: Stack(children: [
                  Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(12),
                    child: CustomPaint(painter: _ThemeArtPainter(th.$1), size: Size.infinite))),
                  if (selected) PositionedDirectional(end: 5, top: 5, child: Container(width: 24, height: 24,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF2E9E5B)),
                    child: const Icon(Icons.check, color: Colors.white, size: 16))),
                  if (!owned) PositionedDirectional(start: 5, bottom: 5, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .72), borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: gold.withValues(alpha: .7))),
                    child: Text('🍵 ${th.$3}', style: const TextStyle(color: gold, fontSize: 12.5, fontWeight: FontWeight.bold)))),
                ])),
                const SizedBox(height: 7),
                _oneLine(th.$2, const TextStyle(color: cream, fontSize: 13.5, fontWeight: FontWeight.bold),
                  align: Alignment.center),
              ])));
        })),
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

class GameScaffold extends StatelessWidget {
  final String title; final Widget body;
  const GameScaffold({super.key, required this.title, required this.body});
  @override Widget build(BuildContext context) => dirWrap(Scaffold(
    appBar: AppBar(title: Text(title), backgroundColor: teal, foregroundColor: cream),
    body: Container(margin: const EdgeInsets.all(12), padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: tableColor(), borderRadius: BorderRadius.circular(24), border: Border.all(color: gold, width: 2)),
      child: body),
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
  Future<void> _tap(Dom d) async {
    if (!myTurn || over || !playable(d)) return;
    final canL = d.a == left || d.b == left, canR = d.a == right || d.b == right;
    var atLeft = canL && !canR;
    if (canL && canR && left != right) {
      final choice = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
        title: Text(S.t('لە کوێ دایبنێیت؟','أين تضعها؟','Place where?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('${S.t('چەپ','يسار','Left')} ($left)')),
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('${S.t('ڕاست','يمين','Right')} ($right)')),
        ]));
      if (choice == null) return;
      atLeft = choice;
    }
    setState(() { _place(hand, d, atLeft); myTurn = false; msg = S.t('نۆرەی کۆمپیوتەرە','دور الكمبيوتر','Computer turn'); });
    if (hand.isEmpty) { over = true; if (mounted) endGame(context, true, S.t('هەموو پولەکانت تەواو کرد','أنهيت كل قطعك','You played all your tiles')); return; }
    Timer(const Duration(milliseconds: 800), _aiTurn);
  }
  void _draw() {
    if (!myTurn || over) return;
    if (hand.any(playable)) { setState(() => msg = S.t('پولێکی گونجاوت هەیە، دایبنێ','لديك قطعة مناسبة','You have a playable tile')); return; }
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
  Widget _tile(Dom d, {bool small = false, bool glow = false}) => Container(
    width: small ? 44 : 56, height: small ? 28 : 36, margin: const EdgeInsets.all(2),
    decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(6),
      border: Border.all(color: glow ? gold : Colors.black54, width: glow ? 3 : 1),
      boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(1, 2))]),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      Text('${d.a}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: small ? 14 : 17, color: Colors.black87)),
      Container(width: 2, height: 20, color: gold),
      Text('${d.b}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: small ? 14 : 17, color: Colors.black87)),
    ]));
  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('دۆمینە بەرامبەر کۆمپیوتەر','الدومينو ضد الكمبيوتر','Dominoes vs Computer'),
    body: Column(children: [
      Text('🤖 AI: ${ai.length} ${S.t('پول','قطعة','tiles')} • ${S.t('بازاڕ','السوق','Boneyard')}: ${yard.length}',
        style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Expanded(child: SingleChildScrollView(child: Wrap(alignment: WrapAlignment.center,
        children: [for (final d in chain) _tile(d, small: true)]))),
      Text(msg, style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.center, children: [
        for (final d in hand)
          GestureDetector(onTap: () => _tap(d), child: _tile(d, glow: myTurn && playable(d))),
      ]),
      const SizedBox(height: 10),
      FilledButton(onPressed: myTurn ? _draw : null,
        child: Text(S.t('لە بازاڕ هەڵبگرە / نۆرە بڕۆ','اسحب من السوق','Draw / Pass'))),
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
  Widget _point(int i) {
    final v = pts[i];
    final mine = v > 0;
    return GestureDetector(onTap: () => _tapPoint(i), child: Container(
      width: 26, height: 92, margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: i.isEven ? const Color(0xFF8D5A2B) : const Color(0xFFE8D3A8),
        borderRadius: BorderRadius.circular(4)),
      child: Column(mainAxisAlignment: i < 12 ? MainAxisAlignment.end : MainAxisAlignment.start, children: [
        if (v != 0) ...[
          for (var k = 0; k < min(v.abs(), 5); k++)
            Container(width: 20, height: 20, margin: const EdgeInsets.symmetric(vertical: 1),
              decoration: BoxDecoration(shape: BoxShape.circle,
                color: mine ? const Color(0xFFFFF8E7) : const Color(0xFF222222),
                border: Border.all(color: gold)),
              child: k == 0 && v.abs() > 5 ? Center(child: Text('${v.abs()}', style: TextStyle(fontSize: 11, color: mine ? Colors.black : Colors.white))) : null),
        ],
      ])));
  }
  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('تاوڵە بەرامبەر کۆمپیوتەر','الطاولة ضد الكمبيوتر','Backgammon vs Computer'),
    body: Column(children: [
      Text('🤖 ${S.t('دەرهێنراو','المُخرج','Off')}: $offA/15 • Bar: $barA', style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 12; i < 24; i++) _point(i)]),
      Container(height: 14, margin: const EdgeInsets.symmetric(vertical: 4), color: const Color(0xFF5A3A1A)),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (var i = 11; i >= 0; i--) _point(i)]),
      const SizedBox(height: 8),
      Text('${S.t('تۆ','أنت','You')} — ${S.t('دەرهێنراو','المُخرج','Off')}: $offP/15 • Bar: $barP', style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(msg, style: const TextStyle(color: gold, fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      FilledButton(onPressed: (myTurn && dice.isEmpty) ? _roll : null,
        child: Text(S.t('زارەکان هەڵبدە 🎲','ارمِ النرد 🎲','Roll dice 🎲'))),
    ]));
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
  OkTile get okeyTile => OkTile(indicator!.color, indicator!.num == 13 ? 1 : indicator!.num + 1);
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
  Widget _tileW(OkTile t, {VoidCallback? onTap, bool big = false}) => GestureDetector(onTap: onTap,
    child: Container(width: big ? 46 : 40, height: big ? 62 : 54, margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: const Color(0xFFFFF8E7), borderRadius: BorderRadius.circular(7),
        border: Border.all(color: _isWild(t) ? gold : Colors.black38, width: _isWild(t) ? 3 : 1),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(1, 2))]),
      child: Center(child: Text(t.joker ? '★' : '${t.num}',
        style: TextStyle(fontSize: big ? 24 : 20, fontWeight: FontWeight.bold,
          color: t.joker ? gold : colors[t.color])))));
  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('ئۆکەی هەولێر بەرامبەر کۆمپیوتەر','أوكي أربيل ضد الكمبيوتر','Okey Erbil vs Computer'),
    body: Column(children: [
      Text('🤖 AI: ${ai.length} ${S.t('پول','قطعة','tiles')} • ${S.t('کۆمەڵە','الكومة','Pile')}: ${pile.length}',
        style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Column(children: [_tileW(indicator!, big: true), Text(S.t('نیشانە','المؤشر','Indicator'), style: const TextStyle(color: cream, fontSize: 12))]),
        const SizedBox(width: 16),
        Column(children: [_tileW(okeyTile, big: true), Text(S.t('ئۆکەی','أوكي','Okey'), style: const TextStyle(color: gold, fontSize: 12))]),
        const SizedBox(width: 16),
        Column(children: [
          discardTop != null ? _tileW(discardTop!, big: true, onTap: () => _draw(fromDiscard: true))
              : Container(width: 46, height: 62, decoration: BoxDecoration(border: Border.all(color: Colors.white38), borderRadius: BorderRadius.circular(7))),
          Text(S.t('فڕێدراو','المرمية','Discard'), style: const TextStyle(color: cream, fontSize: 12))]),
      ]),
      const SizedBox(height: 10),
      Text(msg, style: const TextStyle(color: gold, fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
      const Spacer(),
      Wrap(alignment: WrapAlignment.center, children: [for (final t in hand) _tileW(t, onTap: () => _discard(t))]),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        FilledButton(onPressed: (myTurn && !drew && hand.length == 14) ? () => _draw() : null,
          child: Text(S.t('لە کۆمەڵە هەڵبگرە','اسحب من الكومة','Draw from pile'))),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => setState(_sort), child: Text(S.t('ڕیز بکە','رتّب','Sort'))),
        const SizedBox(width: 8),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
          onPressed: hand.length == 14 ? _declare : null, child: Text(S.t('ئۆکەی!','أوكي!','Okey!'))),
      ]),
    ]));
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
  Widget _pawn(Color c, String label, {VoidCallback? onTap, bool glow = false}) => GestureDetector(onTap: onTap,
    child: Container(width: 52, height: 52, margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(shape: BoxShape.circle, color: c,
        border: Border.all(color: glow ? gold : Colors.white, width: glow ? 4 : 2),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(1, 3))]),
      child: Center(child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)))));
  String _where(int p) => p == -1 ? S.t('ماڵ','البيت','Yard') : p == 56 ? '🏠' : '$p';
  @override Widget build(BuildContext context) => GameScaffold(
    title: S.t('لودۆ بەرامبەر کۆمپیوتەر','لودو ضد الكمبيوتر','Ludo vs Computer'),
    body: Column(children: [
      Text('🤖 AI (${S.t('شین','أزرق','Blue')})', style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 4; i++) _pawn(Colors.blue, _where(ai[i]))]),
      const Spacer(),
      Text(die == 0 ? '🎲' : '🎲 $die', style: const TextStyle(fontSize: 44)),
      Text(msg, style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
      const SizedBox(height: 10),
      FilledButton(onPressed: (myTurn && !rolled) ? _roll : null,
        child: Text(S.t('زارەکە هەڵبدە 🎲','ارمِ النرد 🎲','Roll dice 🎲'))),
      const Spacer(),
      Text('${S.t('تۆ','أنت','You')} (${S.t('سوور','أحمر','Red')})', style: const TextStyle(color: cream, fontWeight: FontWeight.bold)),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 4; i++)
          _pawn(Colors.red, _where(mine[i]), onTap: () => _tapPawn(i),
            glow: myTurn && rolled && _movable(mine, die).contains(i))]),
      Text(S.t('پولێکی زێڕین هەڵبژێرە بۆ جووڵە • ★ خانەی ئارامە','اختر قطعة ذهبية للتحرك','Tap a glowing pawn to move'),
        style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ]));
}
