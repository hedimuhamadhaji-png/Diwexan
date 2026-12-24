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
  @override Widget build(BuildContext context) {
    final games = [
      ('domino','دۆمینە','الدومينو','Dominoes','🁢',S.t('یەکەم کەس بگاتە ١٠١ خاڵ • بەشداری: ٥٠ پیاڵە','المشاركة: ٥٠ كوبًا','First to 101 • Stake: 50 cups')),
      ('backgammon','تاوڵە','الطاولة','Backgammon','🎲',S.t('١ بە ١ • بەشداری: ٥٠ پیاڵە','١ ضد ١ • ٥٠ كوبًا','1v1 • Stake: 50 cups')),
      ('okey','ئۆکەی','أوكي','Okey','🀄',S.t('هەولێر • بەشداری: ٥٠ پیاڵە','أربيل • ٥٠ كوبًا','Erbil rules • Stake: 50 cups')),
      ('ludo','لودۆ','لودو','Ludo','♟️',S.t('١ بە ١ • بەشداری: ٥٠ پیاڵە','١ ضد ١ • ٥٠ كوبًا','1v1 • Stake: 50 cups')),
    ];
    return dirWrap(Scaffold(body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.asset('assets/icon/icon.png', width: 54, height: 54, fit: BoxFit.cover)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(S.t('دیوەخان','الديوان','Diwexan'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: gold)),
          Text(S.t('شوێنی چا، هاوڕێ و یارییەکانی دیوەخان','مكان الشاي والأصدقاء والألعاب','Tea, friends and Diwexan games'), style: const TextStyle(color: cream, fontSize: 13)),
        ])),
        for (final l in ['ku','ar','en'])
          TextButton(onPressed: () async { S.lang = l; await Wallet.save(); widget.onLang(); setState(() {}); },
            child: Text(l == 'ku' ? 'کوردی' : l == 'ar' ? 'عربي' : 'EN', style: TextStyle(color: S.lang == l ? gold : Colors.white70, fontWeight: FontWeight.bold))),
      ]),
      const SizedBox(height: 12),
      Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withValues(alpha: .5))),
        child: Row(children: [
          const Text('🍵', style: TextStyle(fontSize: 28)), const SizedBox(width: 8),
          Expanded(child: Text('${S.t('پیاڵەی زێڕین','الأكواب الذهبية','Golden Tea Cups')}: ${Wallet.cups}', style: const TextStyle(color: cream, fontSize: 18, fontWeight: FontWeight.bold))),
          FilledButton(onPressed: () async { Wallet.cups += 100; await Wallet.save(); setState(() {}); snack(S.t('ڕیکلامی تێست: +١٠٠ پیاڵە (پارەی ڕاستەقینە نییە)','إعلان تجريبي: +١٠٠','Test ad: +100 cups')); },
            child: Text(S.t('ڕیکلام ببینە','شاهد إعلانًا','Watch ad'))),
        ])),
      const SizedBox(height: 16),
      for (final g in games)
        Card(color: const Color(0xFF0E4A45),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: gold.withValues(alpha: .35))),
          child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(g.$5, style: const TextStyle(fontSize: 40)), const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(S.t(g.$2, g.$3, g.$4), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: cream)),
                Text(g.$6, style: const TextStyle(color: Colors.white70)),
              ])),
            ]),
            const SizedBox(height: 12),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
              onPressed: () => play(g.$1), child: Text(S.t('بەرامبەر کۆمپیوتەر','ضد الكمبيوتر','Vs Computer'))),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => snack(S.t('یاری ئۆنلاین لە وەشانی تێستدا هێشتا نییە','اللعب عبر الإنترنت قريبًا','Online coming soon (test)')),
                child: Text(S.t('یاری ئۆنلاین','العب عبر الإنترنت','Play Online')))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: () => snack(S.t('لەگەڵ هاوڕێیان لە وەشانی تێستدا هێشتا نییە','مع الأصدقاء قريبًا','Friends coming soon (test)')),
                child: Text(S.t('لەگەڵ هاوڕێیان','مع الأصدقاء','With Friends')))),
            ]),
          ]))),
      const SizedBox(height: 8),
      _themes(), _gifts(),
      const SizedBox(height: 18),
      Center(child: Column(children: [
        Text(S.t('وەشانی تێست','نسخة تجريبية','Test version'), style: const TextStyle(color: gold)),
        const Text('© 2026 هێدی حاجی • Hedi Haji — هەموو مافەکان پارێزراون', style: TextStyle(color: Colors.white60, fontSize: 12)),
      ])),
    ]))));
  }
  Widget _themes() {
    final themes = [('flag','ئاڵای کوردستان',0,Colors.green),('jemedani','جەمەدانی ڕەش و سپی',300,Colors.grey),
      ('kilim','نەخشی فەرشی کوردی',350,Colors.deepOrange),('citadel','قەڵای هەولێر',400,Colors.brown),
      ('newroz','ئاگری نەورۆز',500,Colors.red),('gold','زێڕینی پاشایی',600,gold)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(S.t('دیزاینی مێز','تصميم الطاولة','Table design'), style: const TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final th in themes)
          ChoiceChip(avatar: CircleAvatar(backgroundColor: th.$4, radius: 8),
            label: Text(Wallet.themes.contains(th.$1) ? th.$2 : '${th.$2} • ${th.$3} 🍵'),
            selected: Wallet.theme == th.$1,
            onSelected: (_) async {
              if (!Wallet.themes.contains(th.$1)) {
                if (Wallet.cups < th.$3) { snack(S.t('پیاڵەت کەمە','أكوابك قليلة','Not enough cups')); return; }
                Wallet.cups -= th.$3; Wallet.themes.add(th.$1);
              }
              Wallet.theme = th.$1; await Wallet.save(); setState(() {});
            }),
      ]),
    ]);
  }
  Widget _gifts() {
    final gifts = [('🍵','چای گەرم',10),('☕','قاوەی قەزوان',25),('🌼','گوڵە نێرگز',50),('🧣','جەمەدانی',100),('🗡️','خەنجەری زێڕین',250),('🔥','مەشخەڵی نەورۆز',500)];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 16),
      Text(S.t('دیاری بنێرە','أرسل هدية','Send a gift'), style: const TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final g in gifts)
          ActionChip(label: Text('${g.$1} ${g.$2} • ${g.$3}'), onPressed: () async {
            if (Wallet.cups < g.$3) { snack(S.t('پیاڵەت کەمە','أكوابك قليلة','Not enough cups')); return; }
            Wallet.cups -= g.$3; await Wallet.save(); setState(() {}); snack('${g.$1} ${g.$2} ✓');
          }),
      ]),
    ]);
  }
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
