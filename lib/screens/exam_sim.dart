import 'dart:async';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../prompts.dart';
import '../sections.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'studio.dart';

// =====================================================================
// 🎓 محاكاة آيلتس وتوفل (8.1)
// أقسام تدريبية بنمط الامتحانين ووقتهما ودرجة تقديرية.
// ليست اختبارًا رسميًا ولا تمثّل الجهات المالكة للامتحانين.
// =====================================================================

const examNames = {'ielts': 'IELTS', 'toefl': 'TOEFL iBT'};

/// تقدير تقريبي لدرجة آيلتس من نسبة الإجابات الصحيحة
double ieltsBand(double pct) {
  const t = [(90, 8.5), (80, 7.5), (70, 7.0), (60, 6.5), (50, 6.0), (40, 5.5), (30, 5.0), (20, 4.5)];
  for (final x in t) {
    if (pct >= x.$1) return x.$2;
  }
  return 4.0;
}

int toeflScore(double pct) => (pct / 100 * 30).round().clamp(0, 30);

String examScore(String exam, double pct) => exam == 'ielts' ? 'Band ${ieltsBand(pct)}' : '${toeflScore(pct)}/30';

class ExamSimScreen extends StatefulWidget {
  final String exam; // ielts | toefl
  const ExamSimScreen({super.key, required this.exam});
  @override
  State<ExamSimScreen> createState() => _ExamSimScreenState();
}

class _ExamSimScreenState extends State<ExamSimScreen> {
  String? part; // reading | listening | speaking | writing

  bool get ielts => widget.exam == 'ielts';

  @override
  Widget build(BuildContext context) {
    if (part == 'reading' || part == 'listening') {
      return _McqSection(exam: widget.exam, part: part!, onBack: () => setState(() => part = null));
    }
    if (part == 'speaking' || part == 'writing') {
      return _ToeflOpen(part: part!, onBack: () => setState(() => part = null));
    }
    final s = AppScope.of(context);
    final mine = s.tests.where((t) => '${t['t']}'.startsWith('${widget.exam}_')).toList().reversed.take(6).toList();
    final items = [
      ('reading', 'القراءة · Reading', ielts ? 'نص أكاديمي و٦ أسئلة (صح/خطأ/غير مذكور واختيار من متعدد) · ٢٠ دقيقة' : 'نص أكاديمي و٦ أسئلة بأنواع توفل · ١٨ دقيقة', Icons.menu_book_rounded, MC.violet),
      ('listening', 'الاستماع · Listening', ielts ? 'محادثة يومية و٥ أسئلة · تُسمع مرتين' : 'محاضرة أكاديمية قصيرة و٥ أسئلة · تُسمع مرتين', Icons.headphones_rounded, MC.teal),
      ('speaking', 'التحدّث · Speaking', ielts ? 'الأجزاء الثلاثة في قسم الآيلتس' : 'سؤال مستقل: ١٥ ثانية تحضير و٤٥ ثانية كلام', Icons.mic_rounded, MC.coral),
      ('writing', 'الكتابة · Writing', ielts ? 'المهمة الثانية في قسم الآيلتس' : 'الكتابة لنقاش أكاديمي: ١٠ دقائق و١٠٠ كلمة', Icons.edit_note_rounded, MC.goldDeep),
    ];
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('محاكاة ${examNames[widget.exam]}', style: display(22, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Tx('أقسام تدريبية بنمط الامتحان ووقته، ودرجة تقديرية تساعدك على معرفة موقعك.',
              style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
          const SizedBox(height: 8),
          const Tx('⚠️ محاكاة للتدريب فقط، وليست اختبارًا رسميًا ولا صادرة عن الجهات المالكة للامتحان، والدرجة تقديرية.',
              style: TextStyle(color: MC.coral, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.5)),
        ]),
      ),
      for (final it in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () {
                if (ielts && it.$1 == 'speaking') {
                  openPage(context, 'الآيلتس', const IeltsHub());
                } else if (ielts && it.$1 == 'writing') {
                  openPage(context, 'الآيلتس', const IeltsHub());
                } else {
                  setState(() => part = it.$1);
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  CircleAvatar(radius: 26, backgroundColor: it.$5.withValues(alpha: 0.14), child: Icon(it.$4, color: it.$5)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(it.$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(it.$3, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                    ]),
                  ),
                  Icon(Icons.chevron_left_rounded, color: it.$5),
                ]),
              ),
            ),
          ),
        ),
      if (mine.isNotEmpty) ...[
        const SectionTitle('نتائجك في المحاكاة'),
        for (final t in mine)
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              Expanded(child: Text(examPartAr['${t['t']}'.split('_').last] ?? '${t['t']}', style: const TextStyle(fontWeight: FontWeight.w700))),
              Text(examScore(widget.exam, ((t['v'] as num?) ?? 0).toDouble()), style: enText(15, weight: FontWeight.w800, color: MC.violet)),
              const SizedBox(width: 10),
              Text('${t['d']}', style: const TextStyle(color: MC.muted, fontSize: 12)),
            ]),
          ),
      ],
    ]);
  }
}

const examPartAr = {'reading': 'القراءة', 'listening': 'الاستماع', 'speaking': 'التحدّث', 'writing': 'الكتابة'};

/// عدّاد تنازلي صغير
class _Clock extends StatelessWidget {
  final int left;
  const _Clock(this.left);
  @override
  Widget build(BuildContext context) => Pill(
        mmss(left),
        icon: Icons.timer_rounded,
        bg: left <= 60 ? MC.coralSoft : MC.tealSoft,
        fg: left <= 60 ? MC.coral : MC.teal,
      );
}

// ------------------------------------------------------------ القراءة والاستماع
class _McqSection extends StatefulWidget {
  final String exam, part;
  final VoidCallback onBack;
  const _McqSection({required this.exam, required this.part, required this.onBack});
  @override
  State<_McqSection> createState() => _McqSectionState();
}

class _McqSectionState extends State<_McqSection> {
  Map? data;
  bool busy = false, over = false, showScript = false;
  String err = '';
  int left = 0, plays = 0, got = 0;
  Timer? timer;
  double? pct;

  bool get reading => widget.part == 'reading';

  @override
  void dispose() {
    timer?.cancel();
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
      final r = await AiService(s.settings).askJson(Prompts.examSection(s.profile ?? Profile(), widget.exam, widget.part));
      if (r is! Map || r['items'] is! List) throw AiError('لم يصل القسم. حاول مرة أخرى.');
      setState(() {
        data = r;
        left = reading ? (widget.exam == 'ielts' ? 20 : 18) * 60 : 10 * 60;
      });
      timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => left--);
        if (left <= 0) {
          t.cancel();
          setState(() => over = true);
        }
      });
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void play() {
    if (plays >= 2) return;
    setState(() => plays++);
    Voice.I.say('${data!['text']}');
  }

  void done(int sc, int t) {
    timer?.cancel();
    final p = t == 0 ? 0.0 : sc / t * 100;
    final s = AppScope.read(context);
    s.addTest('${widget.exam}_${widget.part}', p, {reading ? 'read' : 'listen': p});
    s.addXp(15);
    setState(() {
      pct = p;
      showScript = true;
    });
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Row(children: [
          IconButton(tooltip: 'رجوع', onPressed: widget.onBack, icon: const Icon(Icons.arrow_forward_rounded)),
          Expanded(child: Text('${examNames[widget.exam]} · ${examPartAr[widget.part]}', style: display(20, weight: FontWeight.w800))),
          if (data != null && pct == null) _Clock(left),
        ]),
        if (data == null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(reading ? 'اقرأ النص وأجب قبل انتهاء الوقت. يمكنك الرجوع إلى النص في أي وقت.' : 'ستسمع المقطع مرتين على الأكثر، كما في الامتحان. النص يظهر بعد الإجابة.',
                  style: const TextStyle(height: 1.6)),
              const SizedBox(height: 12),
              GradientButton(label: 'ابدأ', icon: Icons.play_arrow_rounded, busy: busy, onPressed: load),
              ErrorText(err),
            ]),
          )
        else ...[
          if (reading || showScript)
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Directionality(textDirection: TextDirection.ltr, child: Text('${data!['title'] ?? ''}', style: enText(18, weight: FontWeight.w800))),
                const SizedBox(height: 6),
                Directionality(textDirection: TextDirection.ltr, child: Text('${data!['text'] ?? ''}', style: enText(15.5, height: 1.7))),
              ]),
            )
          else
            Panel(
              child: Row(children: [
                const Icon(Icons.headphones_rounded, color: MC.teal),
                const SizedBox(width: 8),
                Expanded(child: Text('مرات الاستماع المتبقية: ${2 - plays}', style: const TextStyle(fontWeight: FontWeight.w700))),
                FilledButton.icon(onPressed: plays < 2 ? play : null, icon: const Icon(Icons.play_arrow_rounded), label: const Tx('شغّل')),
              ]),
            ),
          if (over && pct == null)
            const Panel(color: MC.coralSoft, child: Tx('انتهى الوقت! الأسئلة التي لم تُجب عنها تُحسب خطأ.', style: TextStyle(fontWeight: FontWeight.w700))),
          McqList(
            items: ((data!['items'] as List?) ?? []).whereType<Map>().toList(),
            skill: reading ? 'read' : 'listen',
            mistakeType: reading ? 'grammar' : 'listen',
            locked: over,
            onAnswer: (a, sc) => got = sc,
            onDone: done,
          ),
          if (over && pct == null)
            GradientButton(
              label: 'احسب درجتي',
              icon: Icons.calculate_rounded,
              onPressed: () => done(got, ((data!['items'] as List?) ?? []).length),
            ),
          if (pct != null)
            Panel(
              gradient: MG.candy,
              child: Row(children: [
                ScoreRing('${pct!.round()}%', pct! / 100),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('الدرجة التقديرية: ${examScore(widget.exam, pct!)}', style: display(17, weight: FontWeight.w800)),
                    const Tx('تقدير تقريبي للتدريب فقط.', style: TextStyle(color: MC.muted, fontSize: 12.5)),
                  ]),
                ),
              ]),
            ),
        ],
      ]);
}

// ------------------------------------------------------------ تحدّث وكتابة توفل
class _ToeflOpen extends StatefulWidget {
  final String part;
  final VoidCallback onBack;
  const _ToeflOpen({required this.part, required this.onBack});
  @override
  State<_ToeflOpen> createState() => _ToeflOpenState();
}

class _ToeflOpenState extends State<_ToeflOpen> {
  Map? data, res;
  bool busy = false, listening = false;
  String err = '', phase = 'idle'; // idle | prep | talk | done
  int left = 0;
  Timer? timer;
  final c = TextEditingController();

  bool get speak => widget.part == 'speaking';

  @override
  void dispose() {
    timer?.cancel();
    c.dispose();
    Voice.I.stopListening();
    super.dispose();
  }

  Future<void> load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.toeflTasks(s.profile ?? Profile()));
      if (r is! Map || r['speak'] is! Map || r['write'] is! Map) throw AiError('لم تصل المهمة. حاول مرة أخرى.');
      setState(() => data = r);
      if (speak) {
        _count(15, () {
          setState(() => phase = 'talk');
          _listen();
          _count(45, _stop);
        });
        setState(() => phase = 'prep');
      } else {
        setState(() => phase = 'talk');
        _count(600, () => setState(() => phase = 'done'));
      }
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _count(int secs, VoidCallback end) {
    timer?.cancel();
    setState(() => left = secs);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) {
        t.cancel();
        end();
      }
    });
  }

  Future<void> _listen() async {
    final ok = await Voice.I.listen(
      pauseFor: const Duration(seconds: 8),
      listenFor: const Duration(seconds: 46),
      onText: (t, _) {
        if (mounted) setState(() => c.text = t);
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    setState(() => listening = ok);
    if (!ok) snack(context, 'الميكروفون غير متاح هنا؛ اكتب إجابتك خلال الوقت.');
  }

  void _stop() {
    Voice.I.stopListening();
    timer?.cancel();
    setState(() {
      listening = false;
      phase = 'done';
    });
  }

  Future<void> grade() async {
    final s = AppScope.read(context);
    if (c.text.trim().split(RegExp(r'\s+')).length < 10) {
      setState(() => err = 'الإجابة قصيرة جدًا للتقييم.');
      return;
    }
    timer?.cancel();
    setState(() {
      busy = true;
      err = '';
      phase = 'done';
    });
    try {
      final w = (data!['write'] as Map);
      final task = speak
          ? 'TOEFL independent speaking (45 seconds): ${(data!['speak'] as Map)['task']}'
          : 'TOEFL Writing for an Academic Discussion (100+ words). Professor: ${w['professor']} Students: ${((w['students'] as List?) ?? []).map((x) => x is Map ? '${x['name']}: ${x['post']}' : '').join(' | ')}';
      final r = await AiService(s.settings).askJson(Prompts.quickGrade(s.profile ?? Profile(), speak ? 'speak' : 'write', task, c.text.trim()), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      final v = (num.tryParse('${r['score']}') ?? 0).toDouble().clamp(0, 100).toDouble();
      s.addTest('toefl_${widget.part}', v, {speak ? 'speak' : 'write': v});
      s.addXp(15);
      setState(() => res = {...r, 'v': v});
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = (data?['write'] as Map?) ?? {};
    final sp = (data?['speak'] as Map?) ?? {};
    final n = c.text.trim().isEmpty ? 0 : c.text.trim().split(RegExp(r'\s+')).length;
    return PageBody(children: [
      Row(children: [
        IconButton(tooltip: 'رجوع', onPressed: widget.onBack, icon: const Icon(Icons.arrow_forward_rounded)),
        Expanded(child: Text('TOEFL · ${examPartAr[widget.part]}', style: display(20, weight: FontWeight.w800))),
        if (phase == 'prep' || phase == 'talk') _Clock(left),
      ]),
      if (data == null)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(speak
                ? 'سيظهر سؤال، ولك ١٥ ثانية للتحضير ثم ٤٥ ثانية للكلام. يبدأ التسجيل تلقائيًا.'
                : 'ستقرأ سؤال الأستاذ ورأيي طالبين، ثم تكتب رأيك (١٠٠ كلمة على الأقل) في ١٠ دقائق.',
                style: const TextStyle(height: 1.6)),
            const SizedBox(height: 12),
            GradientButton(label: 'ابدأ', icon: Icons.play_arrow_rounded, busy: busy, onPressed: load),
            ErrorText(err),
          ]),
        )
      else ...[
        if (speak)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Directionality(textDirection: TextDirection.ltr, child: Text('${sp['task'] ?? ''}', style: enText(17, weight: FontWeight.w700))),
              Text('${sp['task_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
              const SizedBox(height: 8),
              Text(
                phase == 'prep' ? '⏳ حضّر أفكارك…' : (phase == 'talk' ? '🎙️ تكلّم الآن' : 'انتهى الوقت'),
                style: TextStyle(fontWeight: FontWeight.w800, color: phase == 'talk' ? MC.coral : MC.teal),
              ),
            ]),
          )
        else
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Tx('سؤال الأستاذ', style: TextStyle(fontWeight: FontWeight.w800, color: MC.violet)),
              Directionality(textDirection: TextDirection.ltr, child: Text('${w['professor'] ?? ''}', style: enText(15, height: 1.6))),
              const Divider(height: 22),
              for (final st in ((w['students'] as List?) ?? []).whereType<Map>())
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '${st['name']}: ', style: enText(14.5, weight: FontWeight.w800)),
                      TextSpan(text: '${st['post']}', style: enText(14.5, height: 1.5)),
                    ])),
                  ),
                ),
              Text('${w['task_ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 13)),
            ]),
          ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: TextField(
            controller: c,
            minLines: speak ? 3 : 7,
            maxLines: 14,
            enabled: res == null,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: speak ? 'Your spoken answer appears here (or type it)…' : 'Write your response…'),
          ),
        ),
        Align(alignment: AlignmentDirectional.centerEnd, child: Text('$n كلمة', style: const TextStyle(color: MC.muted, fontSize: 12))),
        if (speak && phase == 'talk') TextButton.icon(onPressed: _stop, icon: const Icon(Icons.stop_circle_rounded), label: const Tx('أنهيت')),
        if (res == null && phase != 'prep') GradientButton(label: 'قيّم إجابتي', icon: Icons.fact_check_rounded, busy: busy, onPressed: grade),
        ErrorText(err),
        if (res != null)
          Panel(
            color: MC.tealSoft,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('الدرجة التقديرية: ${toeflScore((res!['v'] as num).toDouble())}/30', style: display(18, color: MC.teal, weight: FontWeight.w800)),
              Text('${res!['feedback'] ?? ''}', style: const TextStyle(height: 1.6)),
              if ('${(res!['fix'] as Map?)?['wrong'] ?? ''}'.isNotEmpty)
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text('${(res!['fix'] as Map)['wrong']}  →  ${(res!['fix'] as Map)['right']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
      ],
    ]);
  }
}
