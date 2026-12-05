import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'words.dart';

// =====================================================================
// 🧠 المفردات: اختر موضوعًا، فيصنع لك الذكاء الاصطناعي عشر كلمات،
// تتعلمها ببطاقات تنقلب، ثم تختبر نفسك، وتُحفظ في «كلماتي».
// =====================================================================

class VTopic {
  final String en, ar;
  final IconData icon;
  final Gradient g;
  const VTopic(this.en, this.ar, this.icon, this.g);
}

const vocabTopics = [
  VTopic('business meetings and negotiation', 'الاجتماعات والتفاوض', Icons.groups_rounded, MG.ocean),
  VTopic('emails and office communication', 'البريد والمراسلات', Icons.mail_rounded, MG.coral),
  VTopic('travel, airports and hotels', 'السفر والمطارات', Icons.flight_takeoff_rounded, MG.mint),
  VTopic('technology and the internet', 'التقنية والإنترنت', Icons.memory_rounded, MG.plum),
  VTopic('health and the human body', 'الصحة والجسم', Icons.favorite_rounded, MG.coral),
  VTopic('money, banking and shopping', 'المال والتسوق', Icons.payments_rounded, MG.gold),
  VTopic('feelings and personality', 'المشاعر والشخصية', Icons.emoji_emotions_rounded, MG.mint),
  VTopic('environment and nature', 'البيئة والطبيعة', Icons.eco_rounded, MG.ocean),
  VTopic('education and learning', 'التعليم والدراسة', Icons.school_rounded, MG.plum),
  VTopic('IELTS academic words', 'كلمات الآيلتس الأكاديمية', Icons.workspace_premium_rounded, MG.gold),
  VTopic('daily life and home', 'الحياة اليومية والبيت', Icons.home_rounded, MG.mint),
  VTopic('food and cooking', 'الطعام والطبخ', Icons.restaurant_rounded, MG.coral),
];

class VocabScreen extends StatelessWidget {
  const VocabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      ImageBanner(
        image: Img.vocab,
        title: 'ثروتك من الكلمات',
        desc: 'في «كلماتي» الآن ${s.words.length} كلمة',
        cta: 'افتح كلماتي',
        height: 160,
        onTap: () => openPage(context, 'كلماتي', const WordsScreen()),
      ),
      const SizedBox(height: 18),
      const SectionTitle('اختر موضوعًا'),
      LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 640 ? 4 : (c.maxWidth >= 420 ? 3 : 2);
        const gap = 12.0;
        final w = (c.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final t in vocabTopics)
            SizedBox(
              width: w,
              height: 112,
              child: Material(
                color: Colors.transparent,
                child: Ink(
                  decoration: BoxDecoration(gradient: t.g, borderRadius: BorderRadius.circular(22)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => openPage(context, t.ar, VocabSetScreen(topic: t)),
                    child: Stack(children: [
                      PositionedDirectional(
                        end: -14,
                        bottom: -14,
                        child: Icon(t.icon, size: 82, color: Colors.white.withValues(alpha: 0.16)),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(t.icon, color: Colors.white, size: 26),
                          const Spacer(),
                          Text(t.ar,
                              maxLines: 2,
                              style: display(14, color: t.g == MG.gold ? MC.night : Colors.white, height: 1.35)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
        ]);
      }),
    ]);
  }
}

// ---------------------------------------------------------------- مجموعة الكلمات
class VocabSetScreen extends StatefulWidget {
  final VTopic topic;
  const VocabSetScreen({super.key, required this.topic});
  @override
  State<VocabSetScreen> createState() => _VocabSetScreenState();
}

class _VocabSetScreenState extends State<VocabSetScreen> {
  List<Map> items = [];
  String? error;
  bool loading = true;
  int i = 0;
  bool flipped = false;
  bool quiz = false;
  int qi = 0, score = 0;
  int? picked;
  List<String> opts = [];
  bool saved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  int _gen = 0;

  /// نطلب الكلمات على دفعتين متوازيتين (5 + 5): تظهر الأولى فور وصولها.
  Future<void> _load() async {
    final s = AppScope.read(context);
    final my = ++_gen;
    setState(() {
      loading = true;
      error = null;
      items = [];
      i = 0;
      known.clear();
      learning.clear();
      flipped = false;
      quiz = false;
      saved = false;
    });
    final avoid = s.avoidList(120);
    final p = s.profile ?? Profile();
    final ai = AiService(s.settings);
    Future<List<Map>> batch(String angle) async {
      final r = await ai.askJson(Prompts.vocabSet(p, widget.topic.en, avoid, angle), quick: true);
      final list = r is List ? r : (r is Map ? (r['words'] is List ? r['words'] as List : r.values.whereType<List>().firstOrNull ?? []) : []);
      return list.whereType<Map>().where((m) => '${m['word'] ?? ''}'.trim().isNotEmpty).toList();
    }

    var errors = 0;
    void add(List<Map> got) {
      if (my != _gen || !mounted) return;
      final have = items.map((m) => '${m['word']}'.toLowerCase()).toSet();
      final fresh = got.where((m) => have.add('${m['word']}'.toLowerCase())).toList();
      s.markSeen(fresh.map((m) => '${m['word']}'));
      setState(() {
        items = [...items, ...fresh];
        if (items.isNotEmpty) loading = false;
      });
    }

    void fail(Object e) {
      errors++;
      if (my != _gen || !mounted) return;
      if (errors == 2 && items.isEmpty) {
        setState(() {
          loading = false;
          error = errText(e);
        });
      }
    }

    await Future.wait([
      batch('nouns and useful phrases').then(add).catchError(fail),
      batch('verbs and adjectives').then(add).catchError(fail),
    ]);
    if (my == _gen && mounted && items.isEmpty && error == null) {
      setState(() {
        loading = false;
        error = 'لم تصل كلمات. حاول مرة أخرى.';
      });
    }
  }

  void _saveAll() {
    AppScope.read(context).addWords([for (final m in items) Word.fromAi(m)]);
    setState(() => saved = true);
    snack(context, 'حُفظت ${items.length} كلمات في «كلماتي»');
  }

  void _startQuiz() {
    setState(() {
      quiz = true;
      qi = 0;
      score = 0;
      picked = null;
    });
    _makeOpts();
  }

  void _makeOpts() {
    final rnd = math.Random();
    final right = '${items[qi]['ar']}';
    final others = items.map((m) => '${m['ar']}').where((a) => a != right).toList()..shuffle(rnd);
    opts = [right, ...others.take(3)]..shuffle(rnd);
  }

  void _pick(String o) {
    if (picked != null) return;
    final ok = o == '${items[qi]['ar']}';
    setState(() {
      picked = opts.indexOf(o);
      if (ok) score++;
    });
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      if (qi + 1 < items.length) {
        setState(() {
          qi++;
          picked = null;
        });
        _makeOpts();
      } else {
        final msg = AppScope.read(context).award(5 + score, 'words');
        setState(() => qi = items.length);
        snack(context, msg);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Rahhal(size: 120, talking: true),
          SizedBox(height: 16),
          Tx('رحّال يجمع لك الكلمات…', style: TextStyle(color: MC.muted)),
        ]),
      );
    }
    if (error != null) {
      return PageBody(children: [ErrorText(error!), const SizedBox(height: 12), GradientButton(label: 'حاول مرة أخرى', onPressed: _load)]);
    }
    return quiz ? _quiz() : _cards();
  }

  final known = <int>{}, learning = <int>{};
  static const _indigo = Color(0xFF4F46E5);

  void _mark(bool ok) {
    setState(() {
      (ok ? known : learning).add(i);
      (ok ? learning : known).remove(i);
      flipped = false;
      if (i + 1 < items.length) i++;
    });
  }

  Widget _round(IconData icon, Color bg, Color fg, VoidCallback on, {double size = 58}) => Material(
        color: bg,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: on,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: fg, size: size * 0.45)),
        ),
      );

  Widget _counter(String n, String label, Color c) => Column(children: [
        Text(n, style: display(18, color: c)),
        Text(label, style: const TextStyle(color: MC.muted, fontSize: 11)),
      ]);

  Widget _cards() {
    final m = items[i];
    final isNew = items.length - known.length - learning.length;
    return Container(
      color: const Color(0xFFF2F3FF),
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        // رأس المجموعة
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: MS.soft),
          child: Column(children: [
            Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: _indigo.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                child: Icon(widget.topic.icon, color: _indigo),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.topic.ar, style: display(16)),
                  Text('${items.length} كلمة', style: const TextStyle(color: MC.muted, fontSize: 12)),
                ]),
              ),
              Text('${i + 1}/${items.length}', textDirection: TextDirection.ltr, style: display(14, color: _indigo)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: (known.length + learning.length) / items.length,
                minHeight: 6,
                backgroundColor: const Color(0xFFE8E9FB),
                valueColor: const AlwaysStoppedAnimation(_indigo),
              ),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _counter('${known.length}', 'أعرفها', MC.mint),
              _counter('${learning.length}', 'أتعلّمها', const Color(0xFFFF6B35)),
              _counter('$isNew', 'جديدة', _indigo),
            ]),
          ]),
        ),
        const SizedBox(height: 18),
        GestureDetector(
          onTap: () => setState(() => flipped = !flipped),
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v.abs() < 200) return;
            setState(() {
              flipped = false;
              if (v < 0 && i + 1 < items.length) i++;
              if (v > 0 && i > 0) i--;
            });
          },
          child: TweenAnimationBuilder<double>(
            key: ValueKey(i),
            tween: Tween(begin: 0, end: flipped ? math.pi : 0),
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOutCubic,
            builder: (context, a, _) {
              final back = a > math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(a),
                child: back
                    ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(math.pi), child: _back(m))
                    : _front(m),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        // أزرار: لا أعرفها · استمع · أعرفها
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _round(Icons.close_rounded, Colors.white, MC.bad, () => _mark(false)),
          const SizedBox(width: 22),
          _round(Icons.volume_up_rounded, const Color(0xFFFF6B35), Colors.white, () => Voice.I.say('${m['word']}'), size: 70),
          const SizedBox(width: 22),
          _round(Icons.check_rounded, Colors.white, MC.mint, () => _mark(true)),
        ]),
        const SizedBox(height: 8),
        const Center(child: Muted('اضغط البطاقة لتقلبها · ✓ أعرفها · ✗ أحتاج مراجعتها', size: 12)),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: GradientButton(
              label: 'اختبر نفسك',
              icon: Icons.quiz_rounded,
              gradient: const LinearGradient(colors: [Color(0xFF6366F1), _indigo]),
              onPressed: items.length >= 4 ? _startQuiz : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GradientButton(
              label: saved ? 'محفوظة' : 'احفظ الكل',
              icon: saved ? Icons.check_rounded : Icons.bookmark_add_rounded,
              gradient: MG.gold,
              textColor: MC.night,
              onPressed: saved ? null : _saveAll,
            ),
          ),
        ]),
        const SizedBox(height: 6),
        TextButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded), label: const Tx('كلمات أخرى')),
      ]),
    );
  }

  Widget _front(Map m) => Container(
        height: 300,
        decoration: BoxDecoration(
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF6366F1), _indigo]),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: _indigo.withValues(alpha: 0.4), blurRadius: 30, offset: const Offset(0, 14))],
        ),
        child: Stack(children: [
          PositionedDirectional(
            end: -30,
            top: -30,
            child: Icon(widget.topic.icon, size: 170, color: Colors.white.withValues(alpha: 0.1)),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if ('${m['pos'] ?? ''}'.isNotEmpty) Pill('${m['pos']}', bg: Colors.white.withValues(alpha: 0.18), fg: Colors.white),
                const SizedBox(height: 14),
                Text('${m['word']}',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    style: enText(38, color: Colors.white, weight: FontWeight.w800)),
                const SizedBox(height: 10),
                Tx('اضغط لترى المعنى', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
              ]),
            ),
          ),
          if (known.contains(i) || learning.contains(i))
            PositionedDirectional(
              top: 14,
              start: 14,
              child: Icon(known.contains(i) ? Icons.check_circle_rounded : Icons.replay_circle_filled_rounded,
                  color: known.contains(i) ? MC.mint : const Color(0xFFFF6B35)),
            ),
        ]),
      );

  Widget _back(Map m) => Container(
        height: 300,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFDCDDFB), width: 2),
          boxShadow: MS.soft,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${m['word']}', textDirection: TextDirection.ltr, style: enText(18, color: _indigo, weight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('${m['ar']}', textAlign: TextAlign.center, style: display(26, color: MC.ink)),
          const SizedBox(height: 16),
          En('${m['example']}', style: enText(16, color: MC.body)),
          const SizedBox(height: 4),
          Text('${m['example_ar'] ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: MC.muted, height: 1.6)),
        ]),
      );

  Widget _quiz() {
    if (qi >= items.length) {
      return PageBody(children: [
        const SizedBox(height: 20),
        const Center(child: Sohail(size: 140, talking: true)),
        const SizedBox(height: 10),
        Center(child: Text('$score / ${items.length}', textDirection: TextDirection.ltr, style: display(40, color: MC.deep))),
        Center(
          child: Muted(score >= items.length - 1 ? 'رائع! هذه الكلمات أصبحت لك.' : 'جيد! راجع البطاقات وحاول مرة أخرى.'),
        ),
        const SizedBox(height: 20),
        GradientButton(label: 'راجع البطاقات', icon: Icons.style_rounded, onPressed: () => setState(() {
              quiz = false;
              i = 0;
            })),
        const SizedBox(height: 10),
        GradientButton(
          label: saved ? 'محفوظة في كلماتي' : 'احفظ كل الكلمات',
          gradient: MG.gold,
          textColor: MC.night,
          onPressed: saved ? null : _saveAll,
        ),
      ]);
    }
    final m = items[qi];
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      Text('سؤال ${qi + 1} من ${items.length}', style: const TextStyle(color: MC.goldDeep, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(26)),
        child: Column(children: [
          const Tx('ما معنى هذه الكلمة؟', style: TextStyle(color: MC.tealText)),
          const SizedBox(height: 8),
          Text('${m['word']}', textDirection: TextDirection.ltr, style: enText(32, color: Colors.white, weight: FontWeight.w700)),
        ]),
      ),
      const SizedBox(height: 16),
      for (final (k, o) in opts.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: picked == null
                ? Colors.white
                : (o == '${m['ar']}' ? MC.mintSoft : (k == picked ? MC.coralSoft : Colors.white)),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _pick(o),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: MC.line)),
                child: Text(o, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
    ]);
  }
}
