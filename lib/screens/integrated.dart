import 'package:flutter/material.dart';

import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'studio.dart';
import 'tests.dart';

// =====================================================================
// 🧩 المهام المتكاملة (4.10): استمع ← أجب ← ناقش بصوتك ← اكتب
// مهارة واحدة تقود إلى الأخرى، كما يحدث في الحياة والدراسة.
// =====================================================================

const _topics = ['العمل عن بُعد', 'السفر الرخيص', 'الذكاء الاصطناعي في المدرسة', 'الرياضة والصحة', 'المدن الذكية', 'التسوّق عبر الإنترنت', 'وسائل التواصل'];

class IntegratedScreen extends StatefulWidget {
  const IntegratedScreen({super.key});
  @override
  State<IntegratedScreen> createState() => _IntegratedScreenState();
}

class _IntegratedScreenState extends State<IntegratedScreen> {
  Map? data;
  int step = 0; // 0 استماع، 1 نقاش، 2 كتابة، 3 النتيجة
  bool busy = false, listening = false, showScript = false;
  String err = '';
  final topic = TextEditingController();
  late final talk = [TextEditingController(), TextEditingController()];
  final writeC = TextEditingController();
  int talkIdx = 0;
  final scores = <String, double>{};
  Map? speakRes, writeRes;

  @override
  void dispose() {
    topic.dispose();
    for (final c in [...talk, writeC]) {
      c.dispose();
    }
    Voice.I.stopListening();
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
      final r = await AiService(s.settings).askJson(Prompts.integratedTask(s.profile ?? Profile(), topic.text));
      if (r is! Map || '${r['talk'] ?? ''}'.isEmpty) throw AiError('لم تصل المهمة. حاول مرة أخرى.');
      setState(() {
        data = r;
        step = 0;
        scores.clear();
        speakRes = writeRes = null;
        for (final c in [...talk, writeC]) {
          c.clear();
        }
      });
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> dictate(int i) async {
    if (listening) {
      await Voice.I.stopListening();
      setState(() => listening = false);
      return;
    }
    setState(() => talkIdx = i);
    final base = talk[i].text.trim();
    final ok = await Voice.I.listen(
      pauseFor: const Duration(seconds: 4),
      onText: (t, done) {
        if (!mounted) return;
        setState(() {
          talk[i].text = base.isEmpty ? t : '$base $t';
          if (done) listening = false;
        });
      },
      onStop: () {
        if (mounted) setState(() => listening = false);
      },
    );
    if (!mounted) return;
    if (!ok) {
      snack(context, 'الميكروفون غير متاح هنا؛ اكتب إجابتك كما لو كنت تتكلم.');
    } else {
      setState(() => listening = true);
    }
  }

  Future<void> grade(String skill) async {
    final s = AppScope.read(context);
    final q = ((data!['discuss'] as List?) ?? []).map((e) => '$e').toList();
    final answer = skill == 'speak'
        ? [for (var i = 0; i < talk.length; i++) 'Q: ${i < q.length ? q[i] : ''}\nA: ${talk[i].text.trim()}'].join('\n')
        : writeC.text.trim();
    final words = (skill == 'speak' ? talk.map((c) => c.text).join(' ') : answer).trim().split(RegExp(r'\s+')).length;
    if (words < (skill == 'speak' ? 12 : 30)) {
      setState(() => err = skill == 'speak' ? 'أجب عن السؤالين بجمل أكثر قليلًا.' : 'اكتب ${30 - words} كلمة أخرى على الأقل.');
      return;
    }
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final task = skill == 'speak'
          ? 'Discuss these questions about a talk on "${data!['title']}": ${q.join(' / ')}'
          : '${data!['write']} (use ideas from the talk: ${data!['talk']})';
      final r = await AiService(s.settings).askJson(Prompts.quickGrade(s.profile ?? Profile(), skill, task, answer), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      final v = (num.tryParse('${r['score']}') ?? 0).toDouble().clamp(0, 100).toDouble();
      s.logSkill(skill, v, 'integrated');
      setState(() {
        scores[skill] = v;
        if (skill == 'speak') {
          speakRes = r;
        } else {
          writeRes = r;
        }
      });
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void finish() {
    final s = AppScope.read(context);
    final avg = scores.values.isEmpty ? 0.0 : scores.values.reduce((a, b) => a + b) / scores.length;
    s.addTest('integrated', avg, scores);
    s.addXp(25);
    setState(() => step = 3);
  }

  @override
  Widget build(BuildContext context) {
    if (data == null) {
      return PageBody(children: [
        Panel(
          gradient: MG.candy,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('المهام المتكاملة', style: display(22, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Tx('مهمة واحدة تجمع ثلاث مهارات: تستمع إلى حديث قصير، ثم تناقش فكرته بصوتك، ثم تكتب رأيك مستفيدًا مما سمعت وقلت.',
                style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
          ]),
        ),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: topic, decoration: const InputDecoration(hintText: 'الموضوع (اختياري)')),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final t in _topics) ActionChip(label: Text(t), onPressed: () => setState(() => topic.text = t)),
            ]),
            const SizedBox(height: 12),
            GradientButton(label: 'ابدأ المهمة', icon: Icons.play_arrow_rounded, busy: busy, onPressed: load),
            ErrorText(err),
          ]),
        ),
        const Panel(
          color: MC.goldPale,
          child: Tx('⏱ نحو ١٥ دقيقة · تُسجَّل درجاتك في الاستماع والتحدّث والكتابة، وتظهر المهمة في سجل الاختبارات.',
              style: TextStyle(height: 1.6, fontWeight: FontWeight.w600)),
        ),
      ]);
    }
    const steps = ['استمع', 'ناقش', 'اكتب', 'النتيجة'];
    return PageBody(children: [
      Text('${data!['title_ar'] ?? ''}', style: display(20, weight: FontWeight.w800)),
      Directionality(textDirection: TextDirection.ltr, child: Text('${data!['title'] ?? ''}', style: enText(14, color: MC.muted))),
      const SizedBox(height: 10),
      Row(children: [
        for (final (i, t) in steps.indexed)
          Expanded(
            child: Column(children: [
              Container(
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(color: i <= step ? MC.teal : MC.line, borderRadius: BorderRadius.circular(6)),
              ),
              const SizedBox(height: 4),
              Text(t, style: TextStyle(fontSize: 11.5, color: i == step ? MC.teal : MC.muted, fontWeight: FontWeight.w700)),
            ]),
          ),
      ]),
      const SizedBox(height: 12),
      if (step == 0) ..._listen(),
      if (step == 1) ..._discuss(),
      if (step == 2) ..._write(),
      if (step == 3) _result(),
    ]);
  }

  List<Widget> _listen() => [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.headphones_rounded, color: MC.teal),
              const SizedBox(width: 8),
              const Expanded(child: Tx('استمع إلى الحديث، ودوّن الأفكار الرئيسة في ذهنك.', style: TextStyle(fontWeight: FontWeight.w700))),
              IconButton.filledTonal(tooltip: 'شغّل الحديث', onPressed: () => Voice.I.say('${data!['talk']}'), icon: const Icon(Icons.play_arrow_rounded)),
            ]),
            if (showScript)
              Directionality(textDirection: TextDirection.ltr, child: Text('${data!['talk']}', style: enText(15, height: 1.6, color: MC.body)))
            else
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: scores.containsKey('listen') ? () => setState(() => showScript = true) : null,
                  child: const Tx('النص يظهر بعد الإجابة'),
                ),
              ),
          ]),
        ),
        McqList(
          key: const ValueKey('il'),
          items: (((data!['items'] as List?) ?? []).whereType<Map>()).toList(),
          skill: 'listen',
          mistakeType: 'listen',
          onDone: (sc, t) => setState(() => scores['listen'] = sc / t * 100),
        ),
        if (scores.containsKey('listen'))
          GradientButton(label: 'التالي: ناقش الفكرة', icon: Icons.arrow_back_rounded, onPressed: () => setState(() => step = 1)),
      ];

  List<Widget> _discuss() {
    final q = ((data!['discuss'] as List?) ?? []).map((e) => '$e').toList();
    final qa = ((data!['discuss_ar'] as List?) ?? []).map((e) => '$e').toList();
    return [
      for (var i = 0; i < q.length && i < 2; i++)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Directionality(textDirection: TextDirection.ltr, child: Text(q[i], style: enText(16.5, weight: FontWeight.w700))),
            if (i < qa.length) Text(qa[i], style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: talk[i],
                minLines: 2,
                maxLines: 6,
                enabled: speakRes == null,
                decoration: const InputDecoration(hintText: 'Speak (mic) or type…'),
              ),
            ),
            if (speakRes == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => dictate(i),
                  icon: Icon(listening && talkIdx == i ? Icons.stop_circle_rounded : Icons.mic_rounded, color: MC.coral),
                  label: Text(listening && talkIdx == i ? 'إيقاف' : 'أجب بصوتك'),
                ),
              ),
          ]),
        ),
      if (speakRes == null) GradientButton(label: 'قيّم نقاشي', icon: Icons.record_voice_over_rounded, busy: busy, onPressed: () => grade('speak')),
      ErrorText(err),
      if (speakRes != null) ...[
        _feedback(speakRes!, scores['speak'] ?? 0),
        GradientButton(label: 'التالي: اكتب', icon: Icons.arrow_back_rounded, onPressed: () => setState(() => step = 2)),
      ],
    ];
  }

  List<Widget> _write() => [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Directionality(textDirection: TextDirection.ltr, child: Text('${data!['write'] ?? ''}', style: enText(16.5, weight: FontWeight.w700))),
            Text('${data!['write_ar'] ?? ''}', style: const TextStyle(color: MC.muted)),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.ltr,
              child: TextField(
                controller: writeC,
                minLines: 6,
                maxLines: 14,
                enabled: writeRes == null,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Write here…'),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text('${writeC.text.trim().isEmpty ? 0 : writeC.text.trim().split(RegExp(r'\s+')).length} كلمة',
                  style: const TextStyle(color: MC.muted, fontSize: 12)),
            ),
          ]),
        ),
        if (writeRes == null) GradientButton(label: 'صحّح كتابتي', icon: Icons.fact_check_rounded, busy: busy, onPressed: () => grade('write')),
        ErrorText(err),
        if (writeRes != null) ...[
          _feedback(writeRes!, scores['write'] ?? 0),
          GradientButton(label: 'اعرض النتيجة', icon: Icons.emoji_events_rounded, onPressed: finish),
        ],
      ];

  Widget _feedback(Map r, double v) {
    final fix = (r['fix'] as Map?) ?? {};
    return Panel(
      color: MC.tealSoft,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('${v.round()}%', style: display(26, color: MC.teal, weight: FontWeight.w800)),
          const SizedBox(width: 10),
          if ('${r['cefr'] ?? ''}'.isNotEmpty) Pill('${r['cefr']}', bg: Colors.white, fg: MC.teal),
        ]),
        Text('${r['feedback'] ?? ''}', style: const TextStyle(height: 1.6)),
        if ('${fix['wrong'] ?? ''}'.isNotEmpty)
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '${fix['wrong']}', style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough)),
              const TextSpan(text: '  →  '),
              TextSpan(text: '${fix['right']}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700)),
            ])),
          ),
      ]),
    );
  }

  Widget _result() {
    final avg = scores.values.isEmpty ? 0.0 : scores.values.reduce((a, b) => a + b) / scores.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          ScoreRing('${avg.round()}%', avg / 100),
          const SizedBox(width: 14),
          const Expanded(
            child: Tx('أنهيت مهمة متكاملة! هذا النوع من المهام هو الأقرب إلى استخدام اللغة في الدراسة والعمل.',
                style: TextStyle(fontWeight: FontWeight.w700, height: 1.6)),
          ),
        ]),
      ),
      SkillBar(label: AppState.skillAr['listen']!, value: scores['listen'] ?? 0),
      SkillBar(label: AppState.skillAr['speak']!, value: scores['speak'] ?? 0),
      SkillBar(label: AppState.skillAr['write']!, value: scores['write'] ?? 0),
      const SizedBox(height: 10),
      GradientButton(label: 'مهمة جديدة', icon: Icons.refresh_rounded, onPressed: () => setState(() => data = null)),
    ]);
  }
}
