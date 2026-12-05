import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../stories_data.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';

// =====================================================================
// 🎮 الألعاب والتحديات: سلسلة الأيام والمكافأة، وثلاث ألعاب سريعة
// (ترتيب الجمل، تحدّي السرعة، مطابقة الكلمات)، والإنجازات والشارات.
// تعمل كلها دون إنترنت.
// =====================================================================

class GC {
  static const orange = Color(0xFFFF6A1A);
  static const orange2 = Color(0xFFFF9447);
  static const grad = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [orange2, orange]);
  static const bg = Color(0xFFFFF4EC);
}

/// مخزون الكلمات: كلماتك المحفوظة + كلمات القصص
List<(String, String)> wordPool(AppState s) {
  final out = <String, String>{};
  for (final w in s.words) {
    if (w.word.isNotEmpty && w.ar.isNotEmpty) out[w.word] = w.ar;
  }
  for (final st in builtInStories) {
    for (final v in ((st['vocab'] as List?) ?? []).whereType<Map>()) {
      out['${v['en']}'] = '${v['ar']}';
    }
  }
  return out.entries.map((e) => (e.key, e.value)).toList();
}

/// جمل قصيرة من القصص للعبة الترتيب
List<String> sentencePool() {
  final out = <String>[];
  for (final st in builtInStories) {
    for (final p in ((st['paragraphs'] as List?) ?? [])) {
      for (final s in '$p'.split(RegExp(r'(?<=[.!?])\s+'))) {
        final clean = s.replaceAll(RegExp(r'["“”]'), '').trim();
        final n = clean.split(' ').length;
        if (n >= 4 && n <= 10) out.add(clean);
      }
    }
  }
  return out;
}

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  static int bestOf(AppState s, String k) => int.tryParse(s.cache['best_$k'] ?? '') ?? 0;
  static void saveBest(AppState s, String k, int v) {
    if (v > bestOf(s, k)) s.putCache('best_$k', '$v');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final week = [for (var k = 6; k >= 0; k--) DateTime(now.year, now.month, now.day - k)];
    final stamped = s.days.toSet();
    final claimed = s.cache['reward:${dayKey()}'] != null;
    final hist = <String, int>{};
    for (final h in s.history) {
      hist['${h['type']}'] = (hist['${h['type']}'] ?? 0) + 1;
    }
    final badges = [
      ('أول كلمة', Icons.emoji_objects_rounded, s.words.isNotEmpty),
      ('جامع الكلمات', Icons.inventory_2_rounded, s.words.length >= 50),
      ('مداوم أسبوع', Icons.local_fire_department_rounded, s.streak >= 7),
      ('قارئ القصص', Icons.auto_stories_rounded, s.doneStories.length >= 3),
      ('نحوي ماهر', Icons.account_tree_rounded, s.doneLessons.length >= 5),
      ('متحدّث واثق', Icons.mic_rounded, (hist['speak'] ?? 0) >= 5),
      ('كاتب بارع', Icons.edit_rounded, ((hist['email'] ?? 0) + (hist['free'] ?? 0) + (hist['ielts2'] ?? 0)) >= 5),
      ('ألف نقطة', Icons.military_tech_rounded, s.xp >= 1000),
    ];
    final games = [
      ('ترتيب الجمل', 'رتّب الكلمات لتكوّن جملة صحيحة', Icons.view_week_rounded, const Color(0xFF7C5CFF), 'order', const SentenceGame()),
      ('تحدّي السرعة', '60 ثانية: كم معنى تعرف؟', Icons.bolt_rounded, const Color(0xFF2F80ED), 'speed', const SpeedGame()),
      ('مطابقة الكلمات', 'صِل كل كلمة بمعناها', Icons.join_inner_rounded, const Color(0xFF27AE60), 'match', const MatchGame()),
    ];

    return Container(
      color: GC.bg,
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        // بطاقة السلسلة
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: GC.grad,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [BoxShadow(color: GC.orange.withValues(alpha: 0.35), blurRadius: 26, offset: const Offset(0, 12))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 30),
              const SizedBox(width: 8),
              Expanded(child: Text('${s.streak} أيام متتالية', style: display(22, color: Colors.white))),
              Pill('${s.xp} نقطة', icon: Icons.star_rounded, bg: Colors.white, fg: GC.orange),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              for (final d in week)
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: stamped.contains(dayKey(d)) ? Colors.white : Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(children: [
                      Icon(stamped.contains(dayKey(d)) ? Icons.local_fire_department_rounded : Icons.circle_outlined,
                          size: 18, color: stamped.contains(dayKey(d)) ? GC.orange : Colors.white),
                      const SizedBox(height: 2),
                      Text('${d.day}', style: TextStyle(color: stamped.contains(dayKey(d)) ? GC.orange : Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: GC.orange,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: claimed
                  ? null
                  : () {
                      final bonus = (5 + 2 * math.min(s.streak, 10)).toInt();
                      s.addXp(bonus);
                      s.putCache('reward:${dayKey()}', '1');
                      snack(context, 'مكافأة اليوم: +$bonus نقطة 🎁');
                    },
              icon: Icon(claimed ? Icons.check_rounded : Icons.card_giftcard_rounded),
              label: Text(claimed ? 'أخذت مكافأة اليوم' : 'احصل على مكافأة اليوم'),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        const SectionTitle('العب وتعلّم'),
        for (final g in games)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: g.$4,
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => openPage(context, g.$1, g.$6),
                child: Stack(children: [
                  PositionedDirectional(
                    end: -18,
                    bottom: -22,
                    child: Icon(g.$3, size: 120, color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(16)),
                        child: Icon(g.$3, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(g.$1, style: display(18, color: Colors.white)),
                          Text(g.$2, style: const TextStyle(color: Colors.white, fontSize: 13)),
                        ]),
                      ),
                      Column(children: [
                        const Tx('أفضل نتيجة', style: TextStyle(color: Colors.white70, fontSize: 11)),
                        Text('${bestOf(s, g.$5)}', style: display(20, color: Colors.white)),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        const SizedBox(height: 12),
        const SectionTitle('الإنجازات والشارات'),
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth > 640 ? 4 : 2;
          const gap = 10.0;
          final w = (c.maxWidth - (cols - 1) * gap) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final b in badges)
              Container(
                width: w,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: b.$3 ? GC.orange2 : MC.line, width: b.$3 ? 2 : 1),
                ),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: b.$3 ? GC.grad : null,
                      color: b.$3 ? null : MC.line,
                    ),
                    child: Icon(b.$3 ? b.$2 : Icons.lock_rounded, color: b.$3 ? Colors.white : MC.muted, size: 21),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(b.$1,
                        style: TextStyle(fontWeight: FontWeight.w700, color: b.$3 ? MC.ink : MC.muted, fontSize: 13.5)),
                  ),
                ]),
              ),
          ]);
        }),
      ]),
    );
  }
}

// ---------------------------------------------------------------- ترتيب الجمل
class SentenceGame extends StatefulWidget {
  const SentenceGame({super.key});
  @override
  State<SentenceGame> createState() => _SentenceGameState();
}

class _SentenceGameState extends State<SentenceGame> {
  final rnd = math.Random();
  late List<String> pool = (sentencePool()..shuffle(rnd)).take(5).toList();
  int round = 0, score = 0;
  late List<String> bank;
  final picked = <int>[];
  bool? right;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  void _setup() {
    bank = pool[round].split(' ')..shuffle(rnd);
    picked.clear();
    right = null;
  }

  void _check() {
    final ans = picked.map((k) => bank[k]).join(' ');
    final ok = ans == pool[round];
    setState(() => right = ok);
    if (ok) score++;
    Voice.I.say(pool[round]);
  }

  void _next() {
    if (round + 1 >= pool.length) {
      final s = AppScope.read(context);
      s.addXp(score * 2);
      GamesScreen.saveBest(s, 'order', score);
      setState(() => round = pool.length);
      return;
    }
    setState(() {
      round++;
      _setup();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (round >= pool.length) return _Result(score: score, total: pool.length, onAgain: () => setState(() {
          pool = (sentencePool()..shuffle(rnd)).take(5).toList();
          round = 0;
          score = 0;
          _setup();
        }));
    return Container(
      color: GC.bg,
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        _GameHeader(round: round, total: pool.length, score: score),
        const SizedBox(height: 18),
        const Tx('رتّب الكلمات لتكوين الجملة:', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Container(
          constraints: const BoxConstraints(minHeight: 90),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: right == null ? MC.line : (right! ? MC.mint : MC.coral), width: 2),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in picked)
                ActionChip(
                  label: Text(bank[k], style: enText(15, color: MC.ink, weight: FontWeight.w600)),
                  backgroundColor: const Color(0xFFFFE8D9),
                  side: BorderSide.none,
                  onPressed: right != null ? null : () => setState(() => picked.remove(k)),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (var k = 0; k < bank.length; k++)
              if (!picked.contains(k))
                ActionChip(
                  label: Text(bank[k], style: enText(15, color: Colors.white, weight: FontWeight.w600)),
                  backgroundColor: GC.orange,
                  side: BorderSide.none,
                  onPressed: right != null ? null : () => setState(() => picked.add(k)),
                ),
          ]),
        ),
        const SizedBox(height: 20),
        if (right != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: right! ? MC.mintSoft : MC.coralSoft, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(right! ? 'إجابة صحيحة! 🎉' : 'الترتيب الصحيح:', style: TextStyle(fontWeight: FontWeight.w800, color: right! ? MC.ok : MC.bad)),
              if (!right!) En(pool[round], style: enText(15, color: MC.ink)),
            ]),
          ),
        GradientButton(
          label: right == null ? 'تحقّق' : 'التالي',
          gradient: GC.grad,
          onPressed: right == null ? (picked.length == bank.length ? _check : null) : _next,
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- تحدّي السرعة
class SpeedGame extends StatefulWidget {
  const SpeedGame({super.key});
  @override
  State<SpeedGame> createState() => _SpeedGameState();
}

class _SpeedGameState extends State<SpeedGame> {
  final rnd = math.Random();
  late List<(String, String)> pool;
  Timer? timer;
  int left = 60, score = 0, total = 0;
  bool started = false, over = false;
  (String, String)? q;
  List<String> opts = [];
  int? flash; // 1 صح، 0 خطأ

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    pool = wordPool(AppScope.read(context));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      started = true;
      over = false;
      left = 60;
      score = 0;
      total = 0;
    });
    _ask();
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => left--);
      if (left <= 0) {
        t.cancel();
        final s = AppScope.read(context);
        s.addXp(score);
        GamesScreen.saveBest(s, 'speed', score);
        setState(() => over = true);
      }
    });
  }

  void _ask() {
    final w = pool[rnd.nextInt(pool.length)];
    final others = pool.where((x) => x.$2 != w.$2).toList()..shuffle(rnd);
    setState(() {
      q = w;
      opts = [w.$2, ...others.take(3).map((x) => x.$2)]..shuffle(rnd);
      flash = null;
    });
  }

  void _pick(String o) {
    if (over || q == null) return;
    final ok = o == q!.$2;
    total++;
    if (ok) score++;
    setState(() => flash = ok ? 1 : 0);
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted && !over) _ask();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (over) {
      return _Result(score: score, total: total, onAgain: _start, unit: 'إجابة صحيحة في دقيقة');
    }
    if (!started) {
      return Container(
        color: GC.bg,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.bolt_rounded, size: 80, color: Color(0xFF2F80ED)),
            Tx('تحدّي السرعة', style: display(26)),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Tx('لديك 60 ثانية. اختر المعنى الصحيح لأكبر عدد من الكلمات.', textAlign: TextAlign.center),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2F80ED), minimumSize: const Size(200, 52)),
              onPressed: pool.length < 4 ? null : _start,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Tx('ابدأ'),
            ),
          ]),
        ),
      );
    }
    return Container(
      color: GC.bg,
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        Row(children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(
                value: left / 60,
                minHeight: 10,
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation(left > 15 ? const Color(0xFF2F80ED) : MC.coral),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text('$left ث', style: display(18)),
          const SizedBox(width: 12),
          Pill('$score', icon: Icons.check_rounded, bg: MC.mintSoft, fg: MC.ok),
        ]),
        const SizedBox(height: 26),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: flash == null ? const Color(0xFF2F80ED) : (flash == 1 ? MC.mint : MC.coral),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Center(child: Text(q?.$1 ?? '', textDirection: TextDirection.ltr, style: enText(34, color: Colors.white, weight: FontWeight.w800))),
        ),
        const SizedBox(height: 20),
        for (final o in opts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _pick(o),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(o, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- مطابقة الكلمات
class MatchGame extends StatefulWidget {
  const MatchGame({super.key});
  @override
  State<MatchGame> createState() => _MatchGameState();
}

class _MatchGameState extends State<MatchGame> {
  final rnd = math.Random();
  List<(String, String)> pairs = [];
  List<String> en = [], ar = [];
  String? selEn, selAr;
  final done = <String>{};
  int mistakes = 0;
  final sw = Stopwatch();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (pairs.isEmpty) _new();
  }

  void _new() {
    final pool = wordPool(AppScope.read(context))..shuffle(rnd);
    pairs = pool.take(6).toList();
    en = pairs.map((p) => p.$1).toList()..shuffle(rnd);
    ar = pairs.map((p) => p.$2).toList()..shuffle(rnd);
    done.clear();
    mistakes = 0;
    selEn = selAr = null;
    sw
      ..reset()
      ..start();
  }

  void _try() {
    if (selEn == null || selAr == null) return;
    final ok = pairs.any((p) => p.$1 == selEn && p.$2 == selAr);
    if (ok) {
      done.add(selEn!);
      Voice.I.say(selEn!);
    } else {
      mistakes++;
    }
    selEn = selAr = null;
    if (done.length == pairs.length) {
      sw.stop();
      final s = AppScope.read(context);
      final pts = math.max(0, pairs.length * 2 - mistakes);
      s.addXp(pts);
      GamesScreen.saveBest(s, 'match', pts);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (pairs.isNotEmpty && done.length == pairs.length) {
      return _Result(
        score: math.max(0, pairs.length * 2 - mistakes),
        total: pairs.length * 2,
        unit: 'نقطة · ${sw.elapsed.inSeconds} ثانية',
        onAgain: () => setState(_new),
      );
    }
    Widget tile(String t, bool sel, bool ok, VoidCallback on, {bool ltr = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AnimatedOpacity(
            opacity: ok ? 0.35 : 1,
            duration: const Duration(milliseconds: 300),
            child: Material(
              color: ok ? MC.mintSoft : (sel ? const Color(0xFF27AE60) : Colors.white),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: ok ? null : on,
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(t,
                      textDirection: ltr ? TextDirection.ltr : null,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: TextStyle(fontWeight: FontWeight.w700, color: sel ? Colors.white : MC.ink)),
                ),
              ),
            ),
          ),
        );
    return Container(
      color: GC.bg,
      child: PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
        Row(children: [
          Text('${done.length}/${pairs.length}', style: display(18)),
          const Spacer(),
          Pill('أخطاء: $mistakes', bg: MC.coralSoft, fg: MC.bad),
        ]),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(children: [
              for (final t in en)
                tile(t, selEn == t, done.contains(t), () => setState(() {
                      selEn = t;
                      _try();
                    }), ltr: true),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(children: [
              for (final t in ar)
                tile(t, selAr == t, done.any((e) => pairs.any((p) => p.$1 == e && p.$2 == t)), () => setState(() {
                      selAr = t;
                      _try();
                    })),
            ]),
          ),
        ]),
      ]),
    );
  }
}

// ---------------------------------------------------------------- مكوّنات مشتركة
class _GameHeader extends StatelessWidget {
  final int round, total, score;
  const _GameHeader({required this.round, required this.total, required this.score});
  @override
  Widget build(BuildContext context) => Row(children: [
        Text('${round + 1}/$total', style: display(18)),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(
              value: (round + 1) / total,
              minHeight: 10,
              backgroundColor: Colors.white,
              valueColor: const AlwaysStoppedAnimation(GC.orange),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Pill('$score', icon: Icons.star_rounded, bg: Colors.white, fg: GC.orange),
      ]);
}

class _Result extends StatelessWidget {
  final int score, total;
  final String unit;
  final VoidCallback onAgain;
  const _Result({required this.score, required this.total, required this.onAgain, this.unit = 'إجابة صحيحة'});
  @override
  Widget build(BuildContext context) => Container(
        color: GC.bg,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Sohail(size: 120, talking: true),
            const SizedBox(height: 10),
            Text('$score', style: display(56, color: GC.orange)),
            Text(total > 0 ? '$unit (من $total)' : unit, style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 22),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: GC.orange, minimumSize: const Size(220, 52)),
              onPressed: onAgain,
              icon: const Icon(Icons.replay_rounded),
              label: const Tx('العب مرة أخرى'),
            ),
          ]),
        ),
      );
}
