import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'kids.dart' show kidTopics, KidWord;

// =====================================================================
// 🎡 مدينة الألعاب: ألعاب وألغاز وملصقات كرتونية للصغار (وللكبار أيضًا!)
// كل الألعاب تعمل بلا إنترنت، وكل فوز يقرّبك من ملصق جديد في ألبومك.
// =====================================================================

final _rng = math.Random();
List<KidWord> get allKidWords => [for (final t in kidTopics.values) ...t.$3];
List<T> _pick<T>(List<T> l, int n) => (List<T>.of(l)..shuffle(_rng)).take(n).toList();

// ------------------------------------------------------------------ الملصقات والمكافآت
const stickerPool = [
  '🦄', '🐉', '🦖', '🐬', '🦋', '🐼', '🦊', '🐨', '🐯', '🦁', '🐸', '🐙', '🦕', '🐳', '🦩', '🦜', '🐢', '🐝', '🐞', '🦔',
  '🚀', '🛸', '🌈', '⭐', '🌟', '🍭', '🍩', '🧁', '🍉', '🎈', '🎨', '🎸', '🏆', '👑', '💎', '🪐', '🌻', '🍄', '🎠', '🧸',
];

class Stickers {
  static const _k = 'mada_stickers', _w = 'mada_kid_wins';

  static Future<List<String>> all() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final x in jsonDecode(p.getString(_k) ?? '[]') as List) '$x'];
    } catch (_) {
      return [];
    }
  }

  /// كل ثلاثة انتصارات = ملصق جديد. يرجع الملصق إن حصلت عليه.
  static Future<String?> win() async {
    final p = await SharedPreferences.getInstance();
    final w = (p.getInt(_w) ?? 0) + 1;
    await p.setInt(_w, w);
    if (w % 3 != 0) return null;
    final have = await all();
    final left = stickerPool.where((x) => !have.contains(x)).toList();
    if (left.isEmpty) return null;
    final s = left[_rng.nextInt(left.length)];
    await p.setString(_k, jsonEncode([...have, s]));
    return s;
  }

  static Future<int> wins() async => (await SharedPreferences.getInstance()).getInt(_w) ?? 0;
}

/// احتفال بالفوز: نقاط + ملصق كل ثلاث مرات + قصاصات ملوّنة
Future<void> celebrate(BuildContext context, {int xp = 3}) async {
  AppScope.read(context).addXp(xp);
  AppScope.read(context).track('kids_play');
  final s = await Stickers.win();
  if (!context.mounted) return;
  Voice.I.say(['Great job!', 'Well done!', 'Super!', 'Amazing!', 'You did it!'][_rng.nextInt(5)]);
  await showDialog(
    context: context,
    barrierColor: Colors.black26,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(alignment: Alignment.center, children: [
        const Positioned.fill(child: Confetti()),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Sohail(size: 110, talking: true),
            Text('رائع يا بطل! 🎉', style: display(24)),
            Text('+$xp ⭐', style: display(20, color: MC.goldDeep)),
            if (s != null) ...[
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, v, _) => Transform.scale(scale: v, child: Text(s, style: const TextStyle(fontSize: 70))),
              ),
              const Tx('ملصق جديد لألبومك!', style: TextStyle(fontWeight: FontWeight.w900, color: MC.coral)),
            ],
            const SizedBox(height: 10),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Tx('العب مرة أخرى')),
          ]),
        ),
      ]),
    ),
  );
}

/// قصاصات ملوّنة تتساقط
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  final bits = List.generate(40, (i) => (math.Random(i).nextDouble(), math.Random(i * 7).nextDouble(), i));

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: a,
          builder: (context, _) => CustomPaint(painter: _ConfettiPainter(a.value, bits)),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<(double, double, int)> bits;
  _ConfettiPainter(this.t, this.bits);
  static const cols = [Color(0xFFFF5FA8), Color(0xFF7C5CFF), Color(0xFF14A3B8), Color(0xFFF2B01E), Color(0xFF22B07D), Color(0xFFFF8A3D)];
  @override
  void paint(Canvas c, Size s) {
    for (final b in bits) {
      final y = ((t + b.$2) % 1) * (s.height + 40) - 20;
      final x = b.$1 * s.width + math.sin((t * 6 + b.$3) * 1.3) * 18;
      c.save();
      c.translate(x, y);
      c.rotate(t * 10 + b.$3);
      c.drawRect(const Rect.fromLTWH(-4, -7, 8, 14), Paint()..color = cols[b.$3 % cols.length]);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter o) => o.t != t;
}

/// بطاقة نتيجة صغيرة أعلى كل لعبة
Widget _score(int right, int total, {String extra = ''}) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < math.min(total, 10); i++) Icon(i < right ? Icons.star_rounded : Icons.star_border_rounded, color: MC.goldDeep, size: 28),
      if (extra.isNotEmpty) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: Tx(extra, style: const TextStyle(fontWeight: FontWeight.w800))),
    ]);

/// زر خيار كبير وملوّن للأطفال
Widget _bigOption(String label, {required VoidCallback? onTap, Color? color, double size = 44}) => Material(
      color: color ?? Colors.white,
      borderRadius: BorderRadius.circular(24),
      elevation: 2,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: Center(child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: size)))),
      ),
    );

// ------------------------------------------------------------------ البوابة
class FunPark extends StatefulWidget {
  const FunPark({super.key});
  @override
  State<FunPark> createState() => _FunParkState();
}

class _FunParkState extends State<FunPark> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final games = <(String, String, String, Color, Widget)>[
      ('🎈', 'فرقع البالونات', 'اسمع الكلمة وفرقع بالونها', const Color(0xFFFF5FA8), const BalloonPop()),
      ('🃏', 'لعبة الذاكرة', 'اقلب البطاقات وطابق', const Color(0xFF7C5CFF), const MemoryMatch()),
      ('❓', 'ألغاز', 'خمّن: ما أنا؟', const Color(0xFFF2B01E), const RiddlesGame()),
      ('🔤', 'رتّب الحروف', 'اكتب اسم الصورة', const Color(0xFF14A3B8), const SpellIt()),
      ('🕳️', 'الحرف الناقص', 'c _ t … ما الحرف؟', const Color(0xFF22B07D), const MissingLetter()),
      ('🎨', 'لوّن بالإنجليزي', 'Color the sun yellow!', const Color(0xFFFF8A3D), const ColorScene()),
      ('🧮', 'عُدّ وقل', 'How many apples?', const Color(0xFF3D7BFF), const CountIt()),
      ('🐮', 'أصوات الحيوانات', 'من يقول moo؟', const Color(0xFF8B5E3C), const AnimalSounds()),
      ('👆', 'سُهيل يقول', 'Touch your nose!', const Color(0xFFE0569B), const SimonSays()),
      ('👤', 'ظلّ من هذا؟', 'خمّن صاحب الظل', const Color(0xFF5B5BD6), const ShadowMatch()),
      ('🙃', 'من الدخيل؟', 'أيّها لا ينتمي للمجموعة؟', const Color(0xFF0FA39A), const OddOneOut()),
      ('↔️', 'الأضداد', 'big ↔ small', const Color(0xFFB04BE0), const Opposites()),
      ('🏎️', 'سباق السيارات', 'أجب بسرعة لتسبق سُهيل', const Color(0xFFE5484D), const RaceQuiz()),
      ('📒', 'ألبوم الملصقات', 'ملصقاتك الكرتونية', const Color(0xFFFFB020), const StickerAlbum()),
    ];
    return PageBody(children: [
      AnimatedBuilder(
        animation: a,
        builder: (context, _) => Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment(-1 + a.value * 2, -1),
              end: Alignment(1 - a.value, 1),
              colors: const [Color(0xFFFFD6EC), Color(0xFFD9E8FF), Color(0xFFFFF1C9)],
            ),
          ),
          child: Row(children: [
            Transform.rotate(angle: math.sin(a.value * 2 * math.pi) * 0.08, child: const Rahhal(size: 90, showStar: false)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('مدينة الألعاب 🎡', style: display(24)),
                const Tx('العب، واكسب النجوم، واجمع ملصقات كرتونية في ألبومك!', style: TextStyle(height: 1.5)),
              ]),
            ),
            Transform.translate(offset: Offset(0, math.sin(a.value * 4 * math.pi) * 6), child: const Text('🎈', style: TextStyle(fontSize: 40))),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth > 760 ? 4 : (c.maxWidth > 460 ? 3 : 2);
        return GridView.count(
          crossAxisCount: cols,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            for (final (i, g) in games.indexed)
              AnimatedBuilder(
                animation: a,
                builder: (context, child) => Transform.translate(offset: Offset(0, math.sin(a.value * 2 * math.pi + i * 0.7) * 3), child: child),
                child: Material(
                  borderRadius: BorderRadius.circular(26),
                  clipBehavior: Clip.antiAlias,
                  elevation: 2,
                  child: InkWell(
                    onTap: () => openPage(context, g.$2, g.$5),
                    child: Container(
                      decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [g.$4.withValues(alpha: 0.18), g.$4.withValues(alpha: 0.42)])),
                      padding: const EdgeInsets.all(10),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(g.$1, style: const TextStyle(fontSize: 48)),
                        const SizedBox(height: 6),
                        Tx(g.$2, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5)),
                        Tx(g.$3, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(fontSize: 12, color: MC.body)),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    ]);
  }
}

// ------------------------------------------------------------------ 🎈 فرقع البالونات
class BalloonPop extends StatefulWidget {
  const BalloonPop({super.key});
  @override
  State<BalloonPop> createState() => _BalloonPopState();
}

class _BalloonPopState extends State<BalloonPop> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
  List<KidWord> opts = [];
  KidWord? target;
  final popped = <int>{};
  int right = 0, round = 0;
  static const colors = [Color(0xFFFF5FA8), Color(0xFF7C5CFF), Color(0xFF14A3B8), Color(0xFFF2B01E), Color(0xFF22B07D)];

  @override
  void initState() {
    super.initState();
    _next();
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  void _next() {
    opts = _pick(allKidWords, 5);
    target = opts[_rng.nextInt(opts.length)];
    popped.clear();
    setState(() {});
    Future.delayed(const Duration(milliseconds: 300), () => Voice.I.say('Pop the ${target!.en}!'));
  }

  Future<void> _tap(int i) async {
    if (popped.contains(i)) return;
    if (opts[i] == target) {
      setState(() => popped.add(i));
      right++;
      round++;
      if (round % 5 == 0) {
        await celebrate(context);
      }
      if (mounted) Future.delayed(const Duration(milliseconds: 500), _next);
    } else {
      Voice.I.say('That is ${opts[i].en}. Find the ${target!.en}!');
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(
          child: TextButton.icon(onPressed: () => Voice.I.say('Pop the ${target?.en}!'), icon: const Icon(Icons.volume_up_rounded), label: Tx('اسمع: ${target?.ar ?? ''}؟')),
        ),
        SizedBox(
          height: 420,
          child: AnimatedBuilder(
            animation: a,
            builder: (context, _) => LayoutBuilder(builder: (context, c) {
              return Stack(children: [
                for (final (i, w) in opts.indexed)
                  if (!popped.contains(i))
                    Positioned(
                      left: (i + 0.5) / opts.length * c.maxWidth - 40 + math.sin(a.value * 2 * math.pi + i) * 12,
                      top: ((1 - (a.value + i * 0.2) % 1) * (c.maxHeight - 60)),
                      child: GestureDetector(
                        onTap: () => _tap(i),
                        child: Column(children: [
                          Container(
                            width: 80,
                            height: 96,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: colors[i % colors.length],
                              borderRadius: const BorderRadius.all(Radius.elliptical(40, 48)),
                              boxShadow: [BoxShadow(color: colors[i % colors.length].withValues(alpha: 0.4), blurRadius: 10)],
                            ),
                            child: Text(w.emoji, style: const TextStyle(fontSize: 38)),
                          ),
                          Container(width: 2, height: 30, color: Colors.black26),
                        ]),
                      ),
                    )
                  else
                    Positioned(left: (i + 0.5) / opts.length * c.maxWidth - 30, top: 60, child: const Text('💥', style: TextStyle(fontSize: 54))),
              ]);
            }),
          ),
        ),
      ]);
}

// ------------------------------------------------------------------ 🃏 لعبة الذاكرة
class MemoryMatch extends StatefulWidget {
  const MemoryMatch({super.key});
  @override
  State<MemoryMatch> createState() => _MemoryMatchState();
}

class _MemoryMatchState extends State<MemoryMatch> {
  late List<(KidWord, bool)> cards; // (الكلمة، هل هي صورة؟)
  final open = <int>{}, done = <int>{};
  int moves = 0;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    final ws = _pick(allKidWords, 6);
    cards = [for (final w in ws) ...[(w, true), (w, false)]]..shuffle(_rng);
    open.clear();
    done.clear();
    moves = 0;
    setState(() {});
  }

  Future<void> _flip(int i) async {
    if (busy || open.contains(i) || done.contains(i)) return;
    setState(() => open.add(i));
    if (!cards[i].$2) Voice.I.say(cards[i].$1.en);
    if (open.length == 2) {
      moves++;
      busy = true;
      final [x, y] = open.toList();
      await Future.delayed(const Duration(milliseconds: 800));
      if (cards[x].$1 == cards[y].$1) {
        done.addAll([x, y]);
        Voice.I.say(cards[x].$1.en);
      }
      open.clear();
      busy = false;
      if (mounted) setState(() {});
      if (done.length == cards.length && mounted) {
        await celebrate(context, xp: 5);
        _new();
      }
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Center(child: Tx('المحاولات: $moves · طابق الصورة مع الكلمة', style: display(15))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [
            for (final (i, c) in cards.indexed)
              GestureDetector(
                onTap: () => _flip(i),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: open.contains(i) || done.contains(i) ? 1 : 0),
                  duration: const Duration(milliseconds: 300),
                  builder: (context, v, _) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateY(math.pi * v),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: v < 0.5 ? MC.violet : (done.contains(i) ? MC.tealSoft : Colors.white),
                        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)],
                      ),
                      child: v < 0.5
                          ? const Text('⭐', style: TextStyle(fontSize: 30))
                          : Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(math.pi),
                              child: c.$2
                                  ? Text(c.$1.emoji, style: const TextStyle(fontSize: 34))
                                  : Text(c.$1.en, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ]);
}

// ------------------------------------------------------------------ ❓ الألغاز
const riddles = [
  ('I am yellow and long. Monkeys love me.', '🍌', 'أنا أصفر وطويل، والقرود تحبني.'),
  ('I say "meow" and I drink milk.', '🐱', 'أقول «مياو» وأشرب الحليب.'),
  ('I shine in the sky in the day.', '☀️', 'أضيء السماء في النهار.'),
  ('I have four legs and I say "woof".', '🐶', 'لي أربع أرجل وأقول «هَو».'),
  ('You read me. I have many pages.', '📕', 'تقرؤني، ولي صفحات كثيرة.'),
  ('I am cold and sweet. You eat me in summer.', '🍦', 'أنا بارد وحلو، تأكلني في الصيف.'),
  ('I fall from the clouds. I make you wet.', '🌧️', 'أسقط من الغيوم وأبلّلك.'),
  ('I have a long neck and I eat leaves.', '🦒', 'لي رقبة طويلة وآكل أوراق الشجر.'),
  ('I am round. You kick me in a game.', '⚽', 'أنا مستدير، تركلني في اللعب.'),
  ('I come out at night and I am white.', '🌙', 'أظهر ليلًا ولوني أبيض.'),
  ('I am big and grey. I have a long nose.', '🐘', 'أنا كبير ورمادي، ولي أنف طويل.'),
  ('You wear me on your head.', '🎩', 'تلبسني على رأسك.'),
  ('I live in water. I can swim.', '🐟', 'أعيش في الماء وأستطيع السباحة.'),
  ('I am red. I go "nee-naw" to a fire.', '🚒', 'أنا أحمر، وأسرع إلى الحريق.'),
  ('I have wheels. I take children to school.', '🚌', 'لي عجلات، وأوصل الأطفال إلى المدرسة.'),
  ('I am orange and rabbits love me.', '🥕', 'أنا برتقالي والأرانب تحبني.'),
  ('I am the king of the jungle.', '🦁', 'أنا ملك الغابة.'),
  ('I tell you the time.', '⏰', 'أخبرك بالوقت.'),
  ('You sleep on me at night.', '🛏️', 'تنام عليّ في الليل.'),
  ('I am sweet. You eat me on your birthday.', '🎂', 'أنا حلوة، تأكلني في عيد ميلادك.'),
  ('I can fly. I live in a nest.', '🐦', 'أستطيع الطيران وأعيش في عش.'),
  ('I am green and I jump. I say "ribbit".', '🐸', 'أنا أخضر وأقفز.'),
  ('You use me to brush your teeth.', '🪥', 'تستعملني لتنظيف أسنانك.'),
  ('I have a trunk, branches and leaves.', '🌳', 'لي جذع وأغصان وأوراق.'),
  ('I am a house for snails. I am on their back.', '🐌', 'بيتي على ظهري.'),
  ('I am cold and white. Children make a man from me.', '⛄', 'أنا بارد وأبيض، يصنع الأطفال منّي رجلًا.'),
  ('I have keys but I can not open doors.', '🎹', 'لي مفاتيح لكنني لا أفتح الأبواب.'),
  ('I go up when rain comes down.', '☂️', 'أرتفع حين ينزل المطر.'),
  ('I am full of holes but I hold water.', '🧽', 'مليئة بالثقوب لكنني أمسك الماء.'),
  ('The more you take, the more you leave behind.', '👣', 'كلما أخذت منّي تركت خلفك أكثر.'),
];

class RiddlesGame extends StatefulWidget {
  const RiddlesGame({super.key});
  @override
  State<RiddlesGame> createState() => _RiddlesGameState();
}

class _RiddlesGameState extends State<RiddlesGame> {
  late final order = List.generate(riddles.length, (i) => i)..shuffle(_rng);
  int i = 0, right = 0;
  String? pick;
  bool hint = false;
  List<String> opts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final r = riddles[order[i % order.length]];
    final others = _pick(riddles.where((x) => x != r).map((x) => x.$2).toList(), 3);
    opts = [r.$2, ...others]..shuffle(_rng);
    pick = null;
    hint = false;
    setState(() {});
    Voice.I.say('${r.$1} What am I?');
  }

  @override
  Widget build(BuildContext context) {
    final r = riddles[order[i % order.length]];
    return PageBody(children: [
      _score(right % 5, 5),
      const SizedBox(height: 8),
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFFFF1C9), Color(0xFFFFD6EC)]),
        child: Column(children: [
          const Text('🤔', style: TextStyle(fontSize: 54)),
          En(r.$1, textAlign: TextAlign.center, style: display(20)),
          En('What am I?', style: display(17, color: MC.violet)),
          if (hint) Text(r.$3, textAlign: TextAlign.center, style: const TextStyle(color: MC.body)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: () => Voice.I.say('${r.$1} What am I?'), icon: const Icon(Icons.volume_up_rounded)),
            TextButton(onPressed: () => setState(() => hint = true), child: const Tx('مساعدة بالعربية')),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.6,
        children: [
          for (final o in opts)
            _bigOption(o,
                color: pick == null ? null : (o == r.$2 ? MC.tealSoft : (pick == o ? MC.coralSoft : null)),
                onTap: pick != null
                    ? null
                    : () async {
                        setState(() => pick = o);
                        if (o == r.$2) {
                          right++;
                          Voice.I.say('Yes! Great guess!');
                          if (right % 5 == 0) await celebrate(context);
                        } else {
                          Voice.I.say('Not quite. Try the next one!');
                        }
                      }),
        ],
      ),
      if (pick != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GradientButton(
            label: 'اللغز التالي',
            icon: Icons.arrow_back_rounded,
            onPressed: () {
              i++;
              _load();
            },
          ),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ 🔤 رتّب الحروف
class SpellIt extends StatefulWidget {
  const SpellIt({super.key});
  @override
  State<SpellIt> createState() => _SpellItState();
}

class _SpellItState extends State<SpellIt> {
  late KidWord w;
  List<String> pool = [];
  final typed = <int>[];
  int right = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final short = allKidWords.where((x) => x.en.length <= 6 && !x.en.contains(' ')).toList();
    w = short[_rng.nextInt(short.length)];
    pool = w.en.toUpperCase().split('')..shuffle(_rng);
    typed.clear();
    setState(() {});
    Voice.I.say(w.en);
  }

  Future<void> _tap(int k) async {
    if (typed.contains(k)) return;
    setState(() => typed.add(k));
    final word = typed.map((x) => pool[x]).join();
    if (word.length == w.en.length) {
      if (word == w.en.toUpperCase()) {
        right++;
        Voice.I.say('${w.en}! Perfect!');
        if (right % 4 == 0) await celebrate(context);
        if (mounted) Future.delayed(const Duration(milliseconds: 700), _next);
      } else {
        Voice.I.say('Oops! Try again.');
        await Future.delayed(const Duration(milliseconds: 600));
        if (mounted) setState(typed.clear);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 4, 4),
        Center(child: Text(w.emoji, style: const TextStyle(fontSize: 110))),
        Center(child: TextButton.icon(onPressed: () => Voice.I.say(w.en), icon: const Icon(Icons.volume_up_rounded), label: Tx(w.ar))),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < w.en.length; k++)
              Container(
                margin: const EdgeInsets.all(4),
                width: 44,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: MC.violet, width: 4))),
                child: Text(k < typed.length ? pool[typed[k]] : '', style: display(28)),
              ),
          ]),
        ),
        const SizedBox(height: 16),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
            for (final (k, ch) in pool.indexed)
              AnimatedOpacity(
                opacity: typed.contains(k) ? 0.25 : 1,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: () => _tap(k),
                  child: Container(
                    width: 58,
                    height: 58,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(gradient: MG.candy, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 6)]),
                    child: Text(ch, style: display(28)),
                  ),
                ),
              ),
          ]),
        ),
        TextButton(onPressed: () => setState(typed.clear), child: const Tx('امسح')),
      ]);
}

// ------------------------------------------------------------------ 🕳️ الحرف الناقص
class MissingLetter extends StatefulWidget {
  const MissingLetter({super.key});
  @override
  State<MissingLetter> createState() => _MissingLetterState();
}

class _MissingLetterState extends State<MissingLetter> {
  late KidWord w;
  int gap = 0, right = 0;
  List<String> opts = [];
  String? pick;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final l = allKidWords.where((x) => !x.en.contains(' ') && x.en.length >= 3).toList();
    w = l[_rng.nextInt(l.length)];
    gap = _rng.nextInt(w.en.length);
    final ans = w.en[gap];
    final abc = 'abcdefghijklmnopqrstuvwxyz'.split('')..remove(ans);
    opts = [ans, ..._pick(abc, 3)]..shuffle(_rng);
    pick = null;
    setState(() {});
    Voice.I.say(w.en);
  }

  @override
  Widget build(BuildContext context) {
    final shown = [for (var k = 0; k < w.en.length; k++) k == gap ? (pick ?? '_') : w.en[k]].join(' ');
    return PageBody(children: [
      _score(right % 5, 5),
      Center(child: Text(w.emoji, style: const TextStyle(fontSize: 110))),
      Center(child: Text(shown, textDirection: TextDirection.ltr, style: display(40, color: pick == null ? MC.ink : (pick == w.en[gap] ? MC.teal : MC.coral)))),
      Center(child: IconButton(onPressed: () => Voice.I.say(w.en), icon: const Icon(Icons.volume_up_rounded, size: 32))),
      const SizedBox(height: 10),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final o in opts)
            Padding(
              padding: const EdgeInsets.all(6),
              child: SizedBox(
                width: 70,
                height: 70,
                child: _bigOption(o,
                    size: 32,
                    onTap: pick != null
                        ? null
                        : () async {
                            setState(() => pick = o);
                            if (o == w.en[gap]) {
                              right++;
                              Voice.I.say('${w.en}! Yes!');
                              if (right % 5 == 0) await celebrate(context);
                              if (mounted) Future.delayed(const Duration(milliseconds: 900), _next);
                            } else {
                              Voice.I.say('No. The letter is ${w.en[gap]}.');
                              Future.delayed(const Duration(milliseconds: 1500), () {
                                if (mounted) _next();
                              });
                            }
                          }),
              ),
            ),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ 🎨 لوّن بالإنجليزي
const paintColors = [
  ('red', 'أحمر', Color(0xFFE53935)), ('blue', 'أزرق', Color(0xFF1E88E5)), ('green', 'أخضر', Color(0xFF43A047)),
  ('yellow', 'أصفر', Color(0xFFFDD835)), ('orange', 'برتقالي', Color(0xFFFB8C00)), ('purple', 'بنفسجي', Color(0xFF8E24AA)),
  ('pink', 'وردي', Color(0xFFF06292)), ('brown', 'بنّي', Color(0xFF6D4C41)),
];

class ColorScene extends StatefulWidget {
  const ColorScene({super.key});
  @override
  State<ColorScene> createState() => _ColorSceneState();
}

class _ColorSceneState extends State<ColorScene> {
  static const parts = ['sun', 'sky', 'house', 'roof', 'door', 'tree', 'grass', 'car'];
  final filled = <String, int>{};
  int brush = 0, right = 0;
  late List<(String, int)> tasks;
  int step = 0;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    final ps = _pick(parts, 4);
    tasks = [for (final p in ps) (p, _rng.nextInt(paintColors.length))];
    filled.clear();
    step = 0;
    setState(() {});
    _say();
  }

  void _say() {
    if (step < tasks.length) Voice.I.say('Color the ${tasks[step].$1} ${paintColors[tasks[step].$2].$1}.');
  }

  Future<void> _paint(String part) async {
    if (step >= tasks.length) return;
    setState(() => filled[part] = brush);
    final t = tasks[step];
    if (part == t.$1 && brush == t.$2) {
      step++;
      right++;
      if (step >= tasks.length) {
        await celebrate(context, xp: 5);
        _new();
      } else {
        Voice.I.say('Good!');
        Future.delayed(const Duration(milliseconds: 600), _say);
      }
    } else if (part == t.$1) {
      Voice.I.say('That is ${paintColors[brush].$1}. We need ${paintColors[t.$2].$1}.');
    } else {
      Voice.I.say('That is the $part. Find the ${t.$1}.');
    }
  }

  Color? _c(String p) => filled[p] == null ? null : paintColors[filled[p]!].$3;

  Widget _part(String p, Widget Function(Color c) draw, Color base) => GestureDetector(onTap: () => _paint(p), child: draw(_c(p) ?? base));

  @override
  Widget build(BuildContext context) {
    final t = step < tasks.length ? tasks[step] : null;
    return PageBody(children: [
      if (t != null)
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: En('Color the ${t.$1} ${paintColors[t.$2].$1}.', style: display(19))),
            IconButton(onPressed: _say, icon: const Icon(Icons.volume_up_rounded)),
          ]),
        ),
      const SizedBox(height: 8),
      AspectRatio(
        aspectRatio: 1.3,
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          return ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(children: [
              Positioned.fill(child: _part('sky', (col) => Container(color: col), const Color(0xFFF4F4F8))),
              Positioned(left: w * 0.72, top: h * 0.06, child: _part('sun', (col) => Container(width: w * 0.16, height: w * 0.16, decoration: BoxDecoration(shape: BoxShape.circle, color: col, border: Border.all(color: Colors.black54, width: 2))), Colors.white)),
              Positioned(left: 0, right: 0, bottom: 0, height: h * 0.22, child: _part('grass', (col) => Container(decoration: BoxDecoration(color: col, border: const Border(top: BorderSide(color: Colors.black54, width: 2)))), const Color(0xFFFAFAFA))),
              Positioned(left: w * 0.12, bottom: h * 0.2, width: w * 0.36, height: h * 0.36, child: _part('house', (col) => Container(decoration: BoxDecoration(color: col, border: Border.all(color: Colors.black54, width: 2))), Colors.white)),
              Positioned(left: w * 0.08, bottom: h * 0.555, width: w * 0.44, height: h * 0.2, child: _part('roof', (col) => CustomPaint(painter: _Tri(col)), Colors.white)),
              Positioned(left: w * 0.25, bottom: h * 0.2, width: w * 0.1, height: h * 0.18, child: _part('door', (col) => Container(decoration: BoxDecoration(color: col, border: Border.all(color: Colors.black54, width: 2))), Colors.white)),
              Positioned(left: w * 0.62, bottom: h * 0.2, width: w * 0.2, height: h * 0.42, child: _part('tree', (col) => Column(children: [
                    Expanded(flex: 3, child: Container(decoration: BoxDecoration(shape: BoxShape.circle, color: col, border: Border.all(color: Colors.black54, width: 2)))),
                    Expanded(child: Container(width: w * 0.04, color: const Color(0xFF8D6E63))),
                  ]), Colors.white)),
              Positioned(left: w * 0.5, bottom: h * 0.04, width: w * 0.24, height: h * 0.13, child: _part('car', (col) => Container(decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.black54, width: 2)), alignment: Alignment.center, child: const Text('🛞 🛞', style: TextStyle(fontSize: 14))), Colors.white)),
            ]),
          );
        }),
      ),
      const SizedBox(height: 10),
      Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
        for (final (k, pc) in paintColors.indexed)
          GestureDetector(
            onTap: () {
              setState(() => brush = k);
              Voice.I.say(pc.$1);
            },
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: brush == k ? 50 : 40,
                height: brush == k ? 50 : 40,
                decoration: BoxDecoration(shape: BoxShape.circle, color: pc.$3, border: Border.all(color: brush == k ? MC.ink : Colors.white, width: 3)),
              ),
              Text(pc.$1, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
      ]),
    ]);
  }
}

class _Tri extends CustomPainter {
  final Color c;
  _Tri(this.c);
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, s.height)
      ..lineTo(s.width / 2, 0)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(p, Paint()..color = c);
    canvas.drawPath(p, Paint()
      ..color = Colors.black54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant _Tri o) => o.c != c;
}

// ------------------------------------------------------------------ 🧮 عُدّ وقل
const numberWords = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten'];

class CountIt extends StatefulWidget {
  const CountIt({super.key});
  @override
  State<CountIt> createState() => _CountItState();
}

class _CountItState extends State<CountIt> {
  late KidWord w;
  int n = 1, right = 0;
  int? pick;
  List<int> opts = [];

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final l = kidTopics['food']!.$3 + kidTopics['animals']!.$3;
    w = l[_rng.nextInt(l.length)];
    n = 1 + _rng.nextInt(10);
    final o = {n};
    while (o.length < 4) {
      o.add(1 + _rng.nextInt(10));
    }
    opts = o.toList()..shuffle(_rng);
    pick = null;
    setState(() {});
    Voice.I.say('How many ${w.en}s?');
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(child: En('How many ${w.en}s?', style: display(22))),
        const SizedBox(height: 10),
        Panel(
          child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
            for (var k = 0; k < n; k++)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + k * 120),
                curve: Curves.elasticOut,
                builder: (context, v, _) => Transform.scale(scale: v, child: Text(w.emoji, style: const TextStyle(fontSize: 46))),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.4,
          children: [
            for (final o in opts)
              _bigOption('$o  ${numberWords[o]}',
                  size: 24,
                  color: pick == null ? null : (o == n ? MC.tealSoft : (pick == o ? MC.coralSoft : null)),
                  onTap: pick != null
                      ? null
                      : () async {
                          setState(() => pick = o);
                          Voice.I.say(o == n ? '${numberWords[n]}! Yes!' : 'It is ${numberWords[n]}.');
                          if (o == n) {
                            right++;
                            if (right % 5 == 0) await celebrate(context);
                          }
                          Future.delayed(const Duration(milliseconds: 1300), () {
                            if (mounted) _next();
                          });
                        }),
          ],
        ),
      ]);
}

// ------------------------------------------------------------------ 🐮 أصوات الحيوانات
const animalSounds = [
  ('🐮', 'cow', 'moo'), ('🐶', 'dog', 'woof woof'), ('🐱', 'cat', 'meow'), ('🐑', 'sheep', 'baa'), ('🦆', 'duck', 'quack quack'),
  ('🐷', 'pig', 'oink oink'), ('🐴', 'horse', 'neigh'), ('🐓', 'rooster', 'cock-a-doodle-doo'), ('🦁', 'lion', 'roar'), ('🐸', 'frog', 'ribbit'),
  ('🐝', 'bee', 'buzz'), ('🦉', 'owl', 'hoot hoot'), ('🐍', 'snake', 'hiss'), ('🐭', 'mouse', 'squeak'),
];

class AnimalSounds extends StatefulWidget {
  const AnimalSounds({super.key});
  @override
  State<AnimalSounds> createState() => _AnimalSoundsState();
}

class _AnimalSoundsState extends State<AnimalSounds> {
  late (String, String, String) a;
  List<(String, String, String)> opts = [];
  int right = 0;
  String? pick;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    opts = _pick(animalSounds, 4);
    a = opts[_rng.nextInt(4)];
    pick = null;
    setState(() {});
    Voice.I.say('Who says ${a.$3}?');
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(child: En('Who says "${a.$3}"?', style: display(22))),
        Center(child: IconButton(iconSize: 40, onPressed: () => Voice.I.say('Who says ${a.$3}?'), icon: const Icon(Icons.volume_up_rounded))),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (final o in opts)
              _bigOption(o.$1,
                  size: 64,
                  color: pick == null ? null : (o == a ? MC.tealSoft : (pick == o.$2 ? MC.coralSoft : null)),
                  onTap: pick != null
                      ? null
                      : () async {
                          setState(() => pick = o.$2);
                          Voice.I.say(o == a ? 'Yes! The ${a.$2} says ${a.$3}!' : 'The ${o.$2} says ${o.$3}.');
                          if (o == a) {
                            right++;
                            if (right % 5 == 0) await celebrate(context);
                          }
                          Future.delayed(const Duration(milliseconds: 1800), () {
                            if (mounted) _next();
                          });
                        }),
          ],
        ),
      ]);
}

// ------------------------------------------------------------------ 👆 سُهيل يقول
const bodyParts = [('👃', 'nose'), ('👂', 'ear'), ('👁️', 'eye'), ('👄', 'mouth'), ('✋', 'hand'), ('🦶', 'foot'), ('🦷', 'tooth'), ('💪', 'arm'), ('🦵', 'leg'), ('💇', 'hair')];

class SimonSays extends StatefulWidget {
  const SimonSays({super.key});
  @override
  State<SimonSays> createState() => _SimonSaysState();
}

class _SimonSaysState extends State<SimonSays> {
  late (String, String) t;
  List<(String, String)> opts = [];
  int right = 0;
  bool talking = false;

  @override
  void initState() {
    super.initState();
    _next();
  }

  Future<void> _next() async {
    opts = _pick(bodyParts, 6);
    t = opts[_rng.nextInt(6)];
    setState(() => talking = true);
    await Voice.I.say('Suhail says: touch your ${t.$2}!');
    if (mounted) setState(() => talking = false);
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(child: Sohail(size: 120, talking: talking)),
        Center(child: En('Touch your ${t.$2}!', style: display(24))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (final o in opts)
              _bigOption(o.$1, size: 52, onTap: () async {
                if (o == t) {
                  right++;
                  if (right % 5 == 0) await celebrate(context);
                  _next();
                } else {
                  Voice.I.say('That is your ${o.$2}. Touch your ${t.$2}!');
                }
              }),
          ],
        ),
      ]);
}

// ------------------------------------------------------------------ 👤 ظلّ من هذا؟
class ShadowMatch extends StatefulWidget {
  const ShadowMatch({super.key});
  @override
  State<ShadowMatch> createState() => _ShadowMatchState();
}

class _ShadowMatchState extends State<ShadowMatch> {
  late KidWord w;
  List<KidWord> opts = [];
  int right = 0;
  KidWord? pick;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    opts = _pick(kidTopics['animals']!.$3 + kidTopics['food']!.$3 + kidTopics['nature']!.$3, 4);
    w = opts[_rng.nextInt(4)];
    pick = null;
    setState(() {});
    Voice.I.say('Whose shadow is this?');
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: pick == null
                ? ColorFiltered(key: const ValueKey('s'), colorFilter: const ColorFilter.mode(Color(0xFF2A2340), BlendMode.srcIn), child: Text(w.emoji, style: const TextStyle(fontSize: 140)))
                : Text(w.emoji, key: const ValueKey('c'), style: const TextStyle(fontSize: 140)),
          ),
        ),
        Center(child: En('Whose shadow is this?', style: display(20))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.4,
          children: [
            for (final o in opts)
              _bigOption(o.en,
                  size: 24,
                  color: pick == null ? null : (o == w ? MC.tealSoft : (pick == o ? MC.coralSoft : null)),
                  onTap: pick != null
                      ? null
                      : () async {
                          setState(() => pick = o);
                          Voice.I.say(o == w ? 'Yes! It is a ${w.en}!' : 'It is a ${w.en}.');
                          if (o == w) {
                            right++;
                            if (right % 5 == 0) await celebrate(context);
                          }
                          Future.delayed(const Duration(milliseconds: 1600), () {
                            if (mounted) _next();
                          });
                        }),
          ],
        ),
      ]);
}

// ------------------------------------------------------------------ 🙃 من الدخيل؟
class OddOneOut extends StatefulWidget {
  const OddOneOut({super.key});
  @override
  State<OddOneOut> createState() => _OddOneOutState();
}

class _OddOneOutState extends State<OddOneOut> {
  List<KidWord> opts = [];
  late KidWord odd;
  String group = '';
  KidWord? pick;
  int right = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final keys = kidTopics.keys.toList()..shuffle(_rng);
    final main = kidTopics[keys[0]]!, other = kidTopics[keys[1]]!;
    group = main.$1;
    odd = other.$3[_rng.nextInt(other.$3.length)];
    opts = [..._pick(main.$3, 3), odd]..shuffle(_rng);
    pick = null;
    setState(() {});
    Voice.I.say('Which one is different?');
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        _score(right % 5, 5),
        Center(child: En('Which one is different?', style: display(22))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.2,
          children: [
            for (final o in opts)
              _bigOption('${o.emoji}\n${pick != null ? o.en : ''}',
                  size: 46,
                  color: pick == null ? null : (o == odd ? MC.tealSoft : (pick == o ? MC.coralSoft : null)),
                  onTap: pick != null
                      ? null
                      : () async {
                          setState(() => pick = o);
                          Voice.I.say(o == odd ? 'Yes! The ${odd.en} is different!' : 'The ${odd.en} is different.');
                          if (o == odd) {
                            right++;
                            if (right % 5 == 0) await celebrate(context);
                          }
                        }),
          ],
        ),
        if (pick != null) ...[
          const SizedBox(height: 8),
          Center(child: Tx('الثلاثة من مجموعة «$group»، و${odd.ar} ليست منها.', style: const TextStyle(fontWeight: FontWeight.w800))),
          TextButton(onPressed: _next, child: const Tx('التالي')),
        ],
      ]);
}

// ------------------------------------------------------------------ ↔️ الأضداد
const opposites = [
  ('big', 'small', '🐘', '🐭'), ('hot', 'cold', '🔥', '🧊'), ('happy', 'sad', '😄', '😢'), ('day', 'night', '☀️', '🌙'),
  ('up', 'down', '⬆️', '⬇️'), ('fast', 'slow', '🐇', '🐢'), ('full', 'empty', '🍯', '🫙'), ('old', 'young', '👴', '👶'),
  ('open', 'closed', '📖', '📕'), ('tall', 'short', '🦒', '🐧'), ('wet', 'dry', '🌧️', '🏜️'), ('loud', 'quiet', '📢', '🤫'),
];

class Opposites extends StatefulWidget {
  const Opposites({super.key});
  @override
  State<Opposites> createState() => _OppositesState();
}

class _OppositesState extends State<Opposites> {
  late (String, String, String, String) p;
  bool flip = false;
  List<String> opts = [];
  String? pick;
  int right = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    p = opposites[_rng.nextInt(opposites.length)];
    flip = _rng.nextBool();
    final ans = flip ? p.$1 : p.$2;
    opts = [ans, ..._pick(opposites.where((x) => x != p).map((x) => _rng.nextBool() ? x.$1 : x.$2).toList(), 2)]..shuffle(_rng);
    pick = null;
    setState(() {});
    Voice.I.say('What is the opposite of ${flip ? p.$2 : p.$1}?');
  }

  @override
  Widget build(BuildContext context) {
    final q = flip ? p.$2 : p.$1, ans = flip ? p.$1 : p.$2;
    return PageBody(children: [
      _score(right % 5, 5),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Column(children: [Text(flip ? p.$4 : p.$3, style: const TextStyle(fontSize: 80)), En(q, style: display(24))]),
        const Padding(padding: EdgeInsets.all(14), child: Text('↔️', style: TextStyle(fontSize: 36))),
        Column(children: [
          AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: Text(pick == null ? '❓' : (flip ? p.$3 : p.$4), key: ValueKey(pick), style: const TextStyle(fontSize: 80))),
          En(pick == null ? '?' : ans, style: display(24, color: MC.teal)),
        ]),
      ]),
      const SizedBox(height: 10),
      for (final o in opts)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _bigOption(o,
              size: 26,
              color: pick == null ? null : (o == ans ? MC.tealSoft : (pick == o ? MC.coralSoft : null)),
              onTap: pick != null
                  ? null
                  : () async {
                      setState(() => pick = o);
                      Voice.I.say(o == ans ? '$q and $ans! Great!' : 'The opposite of $q is $ans.');
                      if (o == ans) {
                        right++;
                        if (right % 5 == 0) await celebrate(context);
                      }
                      Future.delayed(const Duration(milliseconds: 1700), () {
                        if (mounted) _next();
                      });
                    }),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ 🏎️ سباق السيارات
class RaceQuiz extends StatefulWidget {
  const RaceQuiz({super.key});
  @override
  State<RaceQuiz> createState() => _RaceQuizState();
}

class _RaceQuizState extends State<RaceQuiz> {
  static const goal = 8;
  int me = 0, bot = 0;
  late KidWord w;
  List<KidWord> opts = [];
  Timer? botTimer;
  bool over = false;

  @override
  void initState() {
    super.initState();
    _next();
    botTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (!mounted || over) return;
      setState(() => bot++);
      if (bot >= goal) _end(false);
    });
  }

  @override
  void dispose() {
    botTimer?.cancel();
    super.dispose();
  }

  void _next() {
    opts = _pick(allKidWords, 3);
    w = opts[_rng.nextInt(3)];
    setState(() {});
  }

  Future<void> _end(bool won) async {
    over = true;
    botTimer?.cancel();
    if (won) {
      await celebrate(context, xp: 6);
    } else {
      Voice.I.say('Suhail wins this time! Try again!');
    }
  }

  void _restart() {
    setState(() {
      me = 0;
      bot = 0;
      over = false;
    });
    botTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (!mounted || over) return;
      setState(() => bot++);
      if (bot >= goal) _end(false);
    });
    _next();
  }

  Widget _lane(String car, int pos, Color c) => Container(
        height: 64,
        margin: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: const Color(0xFF55596B), borderRadius: BorderRadius.circular(14)),
        child: LayoutBuilder(builder: (context, k) {
          return Stack(children: [
            Positioned(right: 6, top: 0, bottom: 0, child: Center(child: Text('🏁', style: TextStyle(fontSize: 30, color: c)))),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              left: 4 + (k.maxWidth - 70) * (pos / goal).clamp(0, 1),
              top: 6,
              child: Text(car, style: const TextStyle(fontSize: 44)),
            ),
          ]);
        }),
      );

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(children: [_lane('🏎️', me, MC.coral), _lane('🚙', bot, MC.teal)]),
        ),
        const SizedBox(height: 6),
        Center(child: Tx('أنت: $me · سُهيل: $bot', style: display(16))),
        const SizedBox(height: 10),
        if (!over) ...[
          Center(child: Text(w.emoji, style: const TextStyle(fontSize: 90))),
          for (final o in opts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _bigOption(o.en, size: 26, onTap: () {
                if (o == w) {
                  Voice.I.say(w.en);
                  setState(() => me++);
                  if (me >= goal) {
                    _end(true);
                  } else {
                    _next();
                  }
                } else {
                  Voice.I.say('Oops!');
                  _next();
                }
              }),
            ),
        ] else
          GradientButton(label: me >= goal ? 'سباق جديد 🏆' : 'حاول مرة أخرى', icon: Icons.replay_rounded, onPressed: _restart),
      ]);
}

// ------------------------------------------------------------------ 📒 ألبوم الملصقات
class StickerAlbum extends StatelessWidget {
  const StickerAlbum({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<(List<String>, int)>(
        future: Future(() async => (await Stickers.all(), await Stickers.wins())),
        builder: (context, snap) {
          final have = snap.data?.$1 ?? const [];
          final wins = snap.data?.$2 ?? 0;
          return PageBody(children: [
            Panel(
              gradient: const LinearGradient(colors: [Color(0xFFFFF1C9), Color(0xFFFFD6EC)]),
              child: Column(children: [
                Tx('ألبومك: ${have.length} / ${stickerPool.length}', style: display(20)),
                Tx('كل ٣ انتصارات = ملصق جديد. باقي ${3 - wins % 3} للملصق القادم!'),
              ]),
            ),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 5,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final (i, s) in stickerPool.indexed)
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 250 + i * 30),
                    builder: (context, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: have.contains(s) ? Colors.white : const Color(0xFFEDEDF2),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: have.contains(s) ? const [BoxShadow(color: Color(0x33FF5FA8), blurRadius: 8)] : null,
                      ),
                      child: have.contains(s)
                          ? Text(s, style: const TextStyle(fontSize: 34))
                          : const Text('❔', style: TextStyle(fontSize: 22, color: Colors.black26)),
                    ),
                  ),
              ],
            ),
          ]);
        },
      );
}
