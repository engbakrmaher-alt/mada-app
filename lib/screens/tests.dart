import 'dart:async';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'placement.dart';
import 'studio.dart';

// =====================================================================
// 📝 مركز الاختبارات:
//   • اختبار تشخيصي للمهارات الأربع (قراءة، استماع، كتابة، تحدّث)
//   • بنك أسئلة متدرّج حسب المستوى والموضوع، مع وضع الوقت المحدد
//   • اختبار تحديد المستوى الدوري
//   • سجل الاختبارات ومقارنة كل نتيجة بالتي قبلها
// =====================================================================

const testNamesAr = {
  'diagnostic': 'الاختبار التشخيصي',
  'placement': 'تحديد المستوى',
  'bank': 'بنك الأسئلة',
  'timed': 'اختبار بوقت محدد',
  'integrated': 'مهمة متكاملة',
  'maker': 'اختبار من المولّد',
  'ielts_reading': 'محاكاة آيلتس · القراءة',
  'ielts_listening': 'محاكاة آيلتس · الاستماع',
  'toefl_reading': 'محاكاة توفل · القراءة',
  'toefl_listening': 'محاكاة توفل · الاستماع',
  'toefl_speaking': 'محاكاة توفل · التحدّث',
  'toefl_writing': 'محاكاة توفل · الكتابة',
  'kids': 'اختبار الصغار',
};

class TestsScreen extends StatefulWidget {
  final String start; // home | diagnostic | bank
  const TestsScreen({super.key, this.start = 'home'});
  @override
  State<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<TestsScreen> {
  late String view = widget.start;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (view == 'diagnostic') return _Diagnostic(onBack: () => setState(() => view = 'home'));
    if (view == 'bank') return _Bank(onBack: () => setState(() => view = 'home'));
    final since = s.daysSincePlacement;
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Rahhal(size: 90, showStar: false),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('مركز الاختبارات', style: display(24, weight: FontWeight.w800)),
              const Tx('قِس مهاراتك، وتدرّب بوقت محدد، وقارن كل نتيجة بما قبلها.', style: TextStyle(color: MC.body, fontSize: 13.5)),
            ]),
          ),
        ]),
      ),
      _card(Icons.radar_rounded, 'الاختبار التشخيصي', 'قراءة واستماع وكتابة وتحدّث في نحو ١٢ دقيقة، ودرجة لكل مهارة.', MC.coral,
          () => setState(() => view = 'diagnostic')),
      _card(Icons.quiz_rounded, 'بنك الأسئلة', 'الأزمنة، حروف الجر، أدوات التعريف، الكلمات المتشابهة… مع وقت محدد إن شئت.', MC.violet,
          () => setState(() => view = 'bank')),
      _card(
          Icons.flag_rounded,
          'اختبار تحديد المستوى',
          since == null ? 'لم تُجرِه بعد. ٢٤ سؤالًا من A1 إلى C2.' : 'آخر مرة قبل $since يومًا. ننصح بإعادته كل شهر لقياس تطورك.',
          MC.sky, () async {
        final lvl = await openPage<String>(context, 'اختبار المستوى', const PlacementScreen());
        if (lvl != null && context.mounted) {
          final p = (s.profile ?? Profile()).copy()..level = lvl;
          s.saveProfile(p);
          snack(context, 'حُدّث مستواك');
        }
      }),
      const SizedBox(height: 8),
      const SectionTitle('سجل الاختبارات'),
      if (s.tests.isEmpty)
        const Panel(child: Muted('لم تُجرِ أي اختبار بعد. ابدأ بالاختبار التشخيصي لتعرف نقطة انطلاقك.'))
      else
        TestHistory(tests: s.tests),
    ]);
  }

  Widget _card(IconData icon, String title, String sub, Color c, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(color: c.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: Icon(icon, color: c, size: 28),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: MC.ink)),
                    Text(sub, style: const TextStyle(color: MC.muted, fontSize: 13)),
                  ]),
                ),
                Icon(Icons.chevron_left_rounded, color: c),
              ]),
            ),
          ),
        ),
      );
}

/// سجل الاختبارات مع الفرق عن الاختبار السابق من النوع نفسه
class TestHistory extends StatelessWidget {
  final List<Map<String, dynamic>> tests;
  const TestHistory({super.key, required this.tests});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final list = tests.reversed.take(15).toList();
    for (final t in list) {
      final idx = tests.indexOf(t);
      final prev = tests.sublist(0, idx).lastWhere((x) => x['t'] == t['t'], orElse: () => const {});
      final v = (t['v'] as num?)?.toInt() ?? 0;
      final pv = (prev['v'] as num?)?.toInt();
      final delta = pv == null ? null : v - pv;
      final parts = ((t['parts'] as Map?) ?? {});
      rows.add(Panel(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(testNamesAr[t['t']] ?? '${t['t']}', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.ink)),
                Text('${t['d']}', style: const TextStyle(color: MC.muted, fontSize: 12)),
              ]),
            ),
            Text('$v%', style: display(22, color: MC.teal, weight: FontWeight.w800)),
            if (delta != null) ...[
              const SizedBox(width: 8),
              Pill(
                '${delta >= 0 ? '+' : ''}$delta',
                bg: delta >= 0 ? MC.mintSoft : MC.coralSoft,
                fg: delta >= 0 ? MC.ok : MC.bad,
                icon: delta >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              ),
            ],
          ]),
          if (parts.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final e in parts.entries) Pill('${AppState.skillAr[e.key] ?? e.key}: ${e.value}%', bg: MC.bg, fg: MC.body),
            ]),
          ],
        ]),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

// =====================================================================
// الاختبار التشخيصي
// =====================================================================
class _Diagnostic extends StatefulWidget {
  final VoidCallback onBack;
  const _Diagnostic({required this.onBack});
  @override
  State<_Diagnostic> createState() => _DiagnosticState();
}

class _DiagnosticState extends State<_Diagnostic> {
  Map? data;
  bool busy = false, listening = false, showText = false;
  String err = '';
  int step = 0; // 0 قراءة، 1 استماع، 2 كتابة، 3 تحدّث، 4 النتيجة
  final scores = <String, double>{};
  final writeC = TextEditingController();
  final speakC = TextEditingController();
  Map? writeRes, speakRes;

  @override
  void dispose() {
    writeC.dispose();
    speakC.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.diagnostic(s.profile ?? Profile()));
      if (r is! Map || r['reading'] is! Map || r['listening'] is! Map) throw AiError('لم يصل الاختبار. حاول مرة أخرى.');
      setState(() => data = r);
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  List<Map> _items(String part) => (((data?[part] as Map?)?['items'] as List?) ?? []).whereType<Map>().toList();

  Future<void> grade(String skill) async {
    final s = AppScope.read(context);
    final c = skill == 'write' ? writeC : speakC;
    if (c.text.trim().split(RegExp(r'\s+')).length < 6) {
      setState(() => err = 'اكتب إجابة أطول قليلًا.');
      return;
    }
    final task = '${((data![skill == 'write' ? 'writing' : 'speaking'] as Map?) ?? {})['task'] ?? ''}';
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.quickGrade(s.profile ?? Profile(), skill, task, c.text.trim()), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      setState(() {
        if (skill == 'write') {
          writeRes = r;
        } else {
          speakRes = r;
        }
        scores[skill] = (num.tryParse('${r['score']}') ?? 0).toDouble().clamp(0, 100).toDouble();
      });
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> dictate() async {
    if (listening) {
      await Voice.I.stopListening();
      setState(() => listening = false);
      return;
    }
    final ok = await Voice.I.listen(
      onText: (t, done) {
        if (!mounted) return;
        setState(() {
          speakC.text = t;
          if (done) listening = false;
        });
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
      pauseFor: const Duration(seconds: 4),
    );
    if (!ok && mounted) {
      snack(context, 'الميكروفون غير متاح على هذا الجهاز؛ اكتب إجابتك بدلًا منه.');
    } else {
      setState(() => listening = true);
    }
  }

  void finish() {
    final s = AppScope.read(context);
    final parts = {for (final e in scores.entries) e.key: e.value};
    final avg = parts.values.isEmpty ? 0.0 : parts.values.reduce((a, b) => a + b) / parts.length;
    s.addTest('diagnostic', avg, parts);
    s.addXp(30);
    setState(() => step = 4);
  }

  @override
  Widget build(BuildContext context) {
    const steps = ['القراءة', 'الاستماع', 'الكتابة', 'التحدّث', 'النتيجة'];
    return PageBody(children: [
      Row(children: [
        IconButton(tooltip: 'رجوع', onPressed: widget.onBack, icon: const Icon(Icons.arrow_forward_rounded)),
        Expanded(child: Tx('الاختبار التشخيصي', style: display(22, weight: FontWeight.w800))),
      ]),
      if (data == null)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const H2('أربع مهارات، أربع خطوات'),
            const Muted('نص للقراءة بثلاثة أسئلة، ومقطع تستمع إليه بثلاثة أسئلة، وكتابة قصيرة، وإجابة شفهية. ستعرف في النهاية درجتك في كل مهارة.', size: 13),
            const SizedBox(height: 12),
            GradientButton(label: 'ابدأ الاختبار', icon: Icons.play_arrow_rounded, busy: busy, onPressed: load),
            ErrorText(err),
          ]),
        )
      else ...[
        Row(children: [
          for (final (i, t) in steps.indexed)
            Expanded(
              child: Column(children: [
                Container(
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(color: i <= step ? MC.coral : MC.line, borderRadius: BorderRadius.circular(6)),
                ),
                const SizedBox(height: 4),
                Text(t, style: TextStyle(fontSize: 11, color: i == step ? MC.coral : MC.muted, fontWeight: FontWeight.w700)),
              ]),
            ),
        ]),
        const SizedBox(height: 12),
        if (step == 0) ..._reading(),
        if (step == 1) ..._listening(),
        if (step == 2) ..._open('write'),
        if (step == 3) ..._open('speak'),
        if (step == 4) _result(),
      ],
    ]);
  }

  List<Widget> _reading() {
    final r = data!['reading'] as Map;
    return [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(textDirection: TextDirection.ltr, child: Text('${r['title'] ?? ''}', style: enText(18, weight: FontWeight.w800))),
          const SizedBox(height: 6),
          Directionality(textDirection: TextDirection.ltr, child: Text('${r['text'] ?? ''}', style: enText(15.5, height: 1.7))),
        ]),
      ),
      McqList(
        key: const ValueKey('dr'),
        items: _items('reading'),
        skill: 'read',
        mistakeType: 'grammar',
        onDone: (sc, t) => setState(() => scores['read'] = sc / t * 100),
      ),
      if (scores.containsKey('read')) GradientButton(label: 'التالي: الاستماع', icon: Icons.arrow_back_rounded, onPressed: () => setState(() => step = 1)),
    ];
  }

  List<Widget> _listening() {
    final l = data!['listening'] as Map;
    return [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.headphones_rounded, color: MC.sky),
            const SizedBox(width: 8),
            const Expanded(child: Tx('استمع إلى المقطع (مرتين على الأكثر)، ثم أجب.', style: TextStyle(fontWeight: FontWeight.w700))),
            IconButton.filledTonal(tooltip: 'تشغيل', onPressed: () => Voice.I.say('${l['text']}'), icon: const Icon(Icons.play_arrow_rounded)),
          ]),
          if (showText)
            Directionality(textDirection: TextDirection.ltr, child: Text('${l['text']}', style: enText(15, height: 1.6, color: MC.body)))
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(onPressed: scores.containsKey('listen') ? () => setState(() => showText = true) : null, child: const Tx('النص يظهر بعد الإجابة')),
            ),
        ]),
      ),
      McqList(
        key: const ValueKey('dl'),
        items: _items('listening'),
        skill: 'listen',
        mistakeType: 'listen',
        onDone: (sc, t) => setState(() => scores['listen'] = sc / t * 100),
      ),
      if (scores.containsKey('listen')) GradientButton(label: 'التالي: الكتابة', icon: Icons.arrow_back_rounded, onPressed: () => setState(() => step = 2)),
    ];
  }

  List<Widget> _open(String skill) {
    final part = (data![skill == 'write' ? 'writing' : 'speaking'] as Map?) ?? {};
    final res = skill == 'write' ? writeRes : speakRes;
    final c = skill == 'write' ? writeC : speakC;
    return [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Directionality(textDirection: TextDirection.ltr, child: Text('${part['task'] ?? ''}', style: enText(16.5, weight: FontWeight.w700))),
          Text('${part['task_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr,
            child: TextField(
              controller: c,
              minLines: skill == 'write' ? 5 : 3,
              maxLines: 10,
              enabled: res == null,
              decoration: InputDecoration(hintText: skill == 'write' ? 'Write here…' : 'Speak (mic) or type your answer…'),
            ),
          ),
          if (skill == 'speak' && res == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: dictate,
                icon: Icon(listening ? Icons.stop_circle_rounded : Icons.mic_rounded, color: MC.coral),
                label: Text(listening ? 'إيقاف' : 'أجب بصوتك'),
              ),
            ),
          const SizedBox(height: 10),
          if (res == null) GradientButton(label: 'صحّح', icon: Icons.fact_check_rounded, busy: busy, onPressed: () => grade(skill)),
          ErrorText(err),
        ]),
      ),
      if (res != null) ...[
        Panel(
          color: MC.tealSoft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text('${scores[skill]?.round() ?? 0}%', style: display(26, color: MC.teal, weight: FontWeight.w800)),
              const SizedBox(width: 10),
              Pill('${res['cefr'] ?? ''}', bg: Colors.white, fg: MC.teal),
            ]),
            Text('${res['feedback'] ?? ''}', style: const TextStyle(height: 1.6)),
            if ('${(res['fix'] as Map?)?['wrong'] ?? ''}'.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text.rich(TextSpan(children: [
                  TextSpan(text: '${(res['fix'] as Map)['wrong']}', style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough)),
                  const TextSpan(text: '  →  '),
                  TextSpan(text: '${(res['fix'] as Map)['right']}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700)),
                ])),
              ),
          ]),
        ),
        GradientButton(
          label: skill == 'write' ? 'التالي: التحدّث' : 'اعرض النتيجة',
          icon: Icons.arrow_back_rounded,
          onPressed: skill == 'write' ? () => setState(() => step = 3) : finish,
        ),
      ],
    ];
  }

  Widget _result() {
    final avg = scores.values.isEmpty ? 0 : scores.values.reduce((a, b) => a + b) / scores.length;
    final weakest = scores.entries.isEmpty ? null : (scores.entries.toList()..sort((a, b) => a.value.compareTo(b.value))).first.key;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          ScoreRing('${avg.round()}%', avg / 100),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              weakest == null ? 'أحسنت!' : 'أقوى مهاراتك تتقدّم، وأكثر ما يحتاج إلى تدريب الآن: ${AppState.skillAr[weakest]}. ستقترح عليك «جلسة اليوم» تمارين له.',
              style: const TextStyle(color: MC.ink, height: 1.6, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
      ),
      for (final e in scores.entries) SkillBar(label: AppState.skillAr[e.key] ?? e.key, value: e.value),
      const SizedBox(height: 10),
      GradientButton(label: 'عودة إلى مركز الاختبارات', icon: Icons.arrow_forward_rounded, onPressed: widget.onBack),
    ]);
  }
}

/// شريط درجة مهارة
class SkillBar extends StatelessWidget {
  final String label;
  final double value;
  final double? trend;
  const SkillBar({super.key, required this.label, required this.value, this.trend});
  @override
  Widget build(BuildContext context) {
    final c = value >= 75 ? MC.ok : (value >= 50 ? MC.peach : MC.coral);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        SizedBox(width: 82, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: MC.ink))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: value / 100, minHeight: 12, backgroundColor: MC.line, valueColor: AlwaysStoppedAnimation(c)),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 40, child: Text('${value.round()}%', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.ink))),
        if (trend != null)
          Icon(
            trend! > 2 ? Icons.trending_up_rounded : (trend! < -2 ? Icons.trending_down_rounded : Icons.trending_flat_rounded),
            color: trend! > 2 ? MC.ok : (trend! < -2 ? MC.bad : MC.muted),
            size: 20,
          ),
      ]),
    );
  }
}

// =====================================================================
// بنك الأسئلة (مع وضع الوقت المحدد)
// =====================================================================
class _Bank extends StatefulWidget {
  final VoidCallback onBack;
  const _Bank({required this.onBack});
  @override
  State<_Bank> createState() => _BankState();
}

class _BankState extends State<_Bank> {
  String cat = 'mixed';
  String level = '';
  bool timed = false, busy = false, timeUp = false;
  String err = '';
  List<Map> items = [];
  int answered = 0, score = 0, left = 0;
  Timer? timer;
  bool saved = false;

  static const cats = [
    ('mixed', 'منوّع'),
    ('tenses', 'الأزمنة'),
    ('prepositions', 'حروف الجر'),
    ('articles', 'أدوات التعريف'),
    ('confusing', 'كلمات متشابهة'),
    ('phrasal', 'أفعال مركّبة'),
    ('vocab', 'مفردات'),
  ];

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> start() async {
    final s = AppScope.read(context);
    final lv = level.isEmpty ? (s.profile?.level ?? 'b1') : level;
    timer?.cancel();
    setState(() {
      busy = true;
      err = '';
      items = [];
      answered = 0;
      score = 0;
      timeUp = false;
      saved = false;
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.questionBank(s.profile ?? Profile(), cat, lv, 10));
      final l = ((r is Map ? r['items'] : null) as List? ?? []).whereType<Map>().where((m) => m['options'] is List).toList();
      if (l.isEmpty) throw AiError('لم تصل أسئلة. حاول مرة أخرى.');
      setState(() {
        items = l;
        left = timed ? l.length * 30 : 0; // ٣٠ ثانية لكل سؤال
      });
      if (timed) {
        timer = Timer.periodic(const Duration(seconds: 1), (t) {
          if (!mounted) return t.cancel();
          setState(() => left--);
          if (left <= 0) {
            t.cancel();
            setState(() => timeUp = true);
            _save();
          }
        });
      }
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _save() {
    if (saved || items.isEmpty) return;
    saved = true;
    timer?.cancel();
    final s = AppScope.read(context);
    final v = score / items.length * 100;
    final skill = cat == 'vocab' || cat == 'confusing' || cat == 'phrasal' ? 'vocab' : 'grammar';
    s.addTest(timed ? 'timed' : 'bank', v, {skill: v});
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return PageBody(children: [
      Row(children: [
        IconButton(tooltip: 'رجوع', onPressed: widget.onBack, icon: const Icon(Icons.arrow_forward_rounded)),
        Expanded(child: Tx('بنك الأسئلة', style: display(22, weight: FontWeight.w800))),
        if (timed && items.isNotEmpty)
          Pill(mmss(left < 0 ? 0 : left), bg: left < 30 ? MC.coralSoft : MC.tealSoft, fg: left < 30 ? MC.bad : MC.teal, icon: Icons.timer_rounded),
      ]),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const H2('الموضوع'),
          Choice<String>(options: cats, value: cat, onChanged: (v) => setState(() => cat = v)),
          const SizedBox(height: 12),
          const H2('المستوى'),
          Choice<String>(
            options: const [('', 'مستواي'), ('a2', 'A2'), ('b1', 'B1'), ('b2', 'B2'), ('c1', 'C1')],
            value: level,
            onChanged: (v) => setState(() => level = v),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: timed,
            onChanged: (v) => setState(() => timed = v),
            title: const Tx('بوقت محدد', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Tx('٣٠ ثانية لكل سؤال؛ للتدرّب على إدارة الوقت كما في الامتحانات.'),
          ),
          GradientButton(label: items.isEmpty ? 'ابدأ (١٠ أسئلة)' : 'أسئلة جديدة', icon: Icons.play_arrow_rounded, busy: busy, onPressed: start),
          ErrorText(err),
        ]),
      ),
      if (timeUp)
        Panel(
          color: MC.coralSoft,
          child: Text('انتهى الوقت! أجبت عن $answered من ${items.length}، والصحيح منها $score.', style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      if (items.isNotEmpty)
        McqList(
          key: ValueKey(items.hashCode),
          items: items,
          locked: timeUp,
          skill: cat == 'vocab' || cat == 'confusing' || cat == 'phrasal' ? 'vocab' : 'grammar',
          onAnswer: (a, sc) => setState(() {
            answered = a;
            score = sc;
          }),
          onDone: (sc, t) {
            score = sc;
            _save();
            setState(() {});
          },
        ),
      if (s.tests.where((t) => t['t'] == 'bank' || t['t'] == 'timed').length > 1) ...[
        const SectionTitle('نتائجك السابقة في البنك'),
        TestHistory(tests: s.tests.where((t) => t['t'] == 'bank' || t['t'] == 'timed').toList()),
      ],
    ]);
  }
}
