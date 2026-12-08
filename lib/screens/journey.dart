import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ai.dart';
import '../journey.dart';
import '../journey_data.dart';
import '../labs.dart';
import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'certificates.dart';
import 'grammar.dart';
import 'kids_play.dart' show FunPark, Confetti;
import 'labs.dart' show LabScreen, labInFlight;
import 'listen.dart';
import 'listen_speak.dart' show SpeakTask, SpeakTaskScreen;
import 'reading_lab.dart';
import 'review.dart';
import 'speak.dart';
import 'vocab.dart';
import 'write.dart';

// =====================================================================
// 🧭 رحلتي: طريق واحد واضح من أول المستوى إلى آخره
// المستوى ← ٨ وحدات ← ٧ خطوات لكل وحدة ← اختبار نهاية المستوى ← المستوى التالي
// =====================================================================

const _stepColors = [Color(0xFFFF5FA8), Color(0xFF14A3B8), Color(0xFF2E9BEA), Color(0xFF7C5CFF), Color(0xFF22B07D), Color(0xFFFF8A3D), Color(0xFFF2B01E)];

String _lv(AppState s) => s.profile?.level ?? 'a1';
int planMinutes(AppState s) => (s.journeyCfg['min'] as num?)?.toInt() ?? 30;
int planDays(AppState s) => (s.journeyCfg['days'] as num?)?.toInt() ?? 5;

// ------------------------------------------------------------------ محتوى الخطوات
/// درس الخطوة (للكلمات والقاعدة والاستماع والقراءة)، أو null للخطوات الأخرى
Lab? journeyLab(String lv, int u, int i) {
  final unit = journeyUnits[lv]![u];
  final st = journeySteps[i];
  final title = '${st.$2} · ${unit.topicAr}';
  final color = _stepColors[i % _stepColors.length];
  final topic = '"${unit.topicEn}"', grammar = '"${unit.grammarEn}"';
  Lab lab(String prompt, {bool listen = false}) =>
      Lab(id: 'j_${st.$1}', title: title, emoji: st.$3, group: 'رحلتي', color: color, listen: listen, prompt: (v, c, l, w) => '${labLevel(lv)} $prompt\n${labSchema()}');
  return switch (st.$1) {
    'vocab' => lab('Unit topic: $topic. Teach the 8 most useful words and phrases for this topic at this level. In items give each one (en), its Arabic meaning (ar) and a short example sentence in note_ar. In text_en write a short text (40–120 words depending on level) that uses them. Write 5 short questions that check the meanings. Keep every field brief.'),
    'grammar' => lab('Unit grammar: $grammar, practised through the topic $topic. In intro_ar explain the rule simply in Modern Standard Arabic (form + when to use it) in 3–4 sentences. In items give 5 short example sentences (en) with Arabic (ar) and a short note_ar. In text_en write a short paragraph (40–100 words) that uses the rule. Write 5 questions (choose the correct form). Put one common mistake Arabs make in tip_ar.'),
    'listen' => lab('Write a natural dialogue about $topic that uses $grammar. Put it in text_en with one speaker per line ("Sara: ..." / "Tom: ..."), 6–12 short lines depending on level. In items list 4 key phrases. Write 5 short listening questions.', listen: true),
    'read' => lab('Write an interesting reading text about $topic (60 words for Pre-A1/A1, up to 250 words for C1/C2) that naturally includes $grammar. Put it in text_en. In items list 5 new words with Arabic. Write 5 questions: main idea, details and one inference.'),
    _ => null,
  };
}

String journeyTestPrompt(String lv, int u) {
  final unit = journeyUnits[lv]![u];
  return 'Write a unit test for an Arab learner at CEFR ${lv.toUpperCase()}: 10 short multiple-choice questions. Half test vocabulary of the topic "${unit.topicEn}", half test the grammar "${unit.grammarEn}". Each has 3 options, one correct. Keep why_ar to one short sentence.';
}

const _quizJson = 'Return ONLY JSON: {"questions":[{"q":"question in English","options":["a","b","c"],"answer":0,"why_ar":"short explanation in Modern Standard Arabic"}]}';

/// تجهيز الخطوتين القادمتين في الخلفية؛ فحين تضغط «ابدأ» يفتح الدرس فورًا
final _prefetching = <String>{};
void prefetchJourney(AppState s) {
  if (s.settings.dataSaver) return;
  final lv = _lv(s);
  var cur = nextStep(s.journey, lv);
  final units = journeyUnits[lv] ?? const [];
  for (var n = 0; n < 2 && cur != null; n++) {
    final (u, i) = cur;
    final key = 'jr:${stepKey(lv, u, journeySteps[i].$1)}';
    if (s.cache[key] == null && !_prefetching.contains(key)) {
      final lab = journeyLab(lv, u, i);
      final prompt = lab != null ? lab.prompt(const {}, '', lv, const []) : (journeySteps[i].$1 == 'test' ? '${journeyTestPrompt(lv, u)}\n$_quizJson' : null);
      if (prompt != null) {
        _prefetching.add(key);
        final f = AiService(s.settings).askJson(prompt);
        labInFlight[key] = f;
        f.then((r) {
          if (r is Map) s.putCache(key, jsonEncode(r));
        }).catchError((_) {}).whenComplete(() {
          _prefetching.remove(key);
          labInFlight.remove(key);
        });
      }
    }
    cur = i + 1 < journeySteps.length ? (u, i + 1) : (u + 1 < units.length ? (u + 1, 0) : null);
  }
}

// ------------------------------------------------------------------ تشغيل خطوة
Future<void> runJourneyStep(BuildContext context, String lv, int u, int i) async {
  final s = AppScope.read(context);
  final unit = journeyUnits[lv]![u];
  final st = journeySteps[i];
  final key = stepKey(lv, u, st.$1);
  final ck = 'jr:$key';
  final title = '${st.$2} · ${unit.topicAr}';
  final color = _stepColors[i % _stepColors.length];
  final nav = Navigator.of(context);
  var closed = false; // هل أُغلقت صفحة الخطوة بالفعل؟
  void done(int score) {
    s.journeyDone(key, score);
    s.track('journey');
    prefetchJourney(s);
    if (st.$1 == 'test' && score < journeyPass) {
      s.cache.remove(ck); // اختبار جديد في المحاولة التالية
      snack(context, 'درجتك $score٪. تحتاج $journeyPass٪ للنجاح؛ راجع كلمات الوحدة وقاعدتها ثم أعد الاختبار.');
      return;
    }
    // زر «المرحلة التالية» يظهر فور الانتهاء
    Future.delayed(const Duration(milliseconds: 600), () {
      if (context.mounted) showNextStepSheet(context, () {
        if (!closed) nav.pop();
      }, lv, done: st.$1 == 'test' ? 'نجحت في اختبار الوحدة بدرجة $score٪' : 'أنجزت «${st.$2}»');
    });
  }

  prefetchJourney(s);
  final lab = journeyLab(lv, u, i);
  if (lab != null) {
    await openPage(context, title, LabScreen(autoStart: true, onComplete: done, lab: lab, cacheKey: ck));
    closed = true;
    return;
  }
  switch (st.$1) {
    case 'speak':
      final secs = {'pa1': 20, 'a1': 30, 'a2': 40, 'b1': 60, 'b2': 75, 'c1': 90, 'c2': 90}[lv] ?? 45;
      await openPage(context, title, SpeakTaskScreen(
        onScore: done,
        task: SpeakTask(
          'journey_speak',
          title,
          '🗣️',
          color,
          'تحدّث عن موضوع الوحدة مستعملًا كلماتها وقاعدتها (${unit.grammarAr}). سُهيل يصحّح لك ويعطيك إجابة نموذجية.',
          secs,
          [
            'Talk about ${unit.topicEn.toLowerCase()} in your life.',
            'Describe something related to ${unit.topicEn.toLowerCase()} that you like or don\'t like, and why.',
            'Tell a short story connected to ${unit.topicEn.toLowerCase()}.',
          ],
          'speaking about ${unit.topicEn} and using ${unit.grammarEn} correctly',
        ),
      ));
    case 'write':
      await openPage(context, title, JourneyWriteScreen(level: lv, unit: unit, onScore: done));
    case 'test':
      await openPage(context, title, JourneyQuizScreen(
        title: 'اختبار الوحدة: ${unit.topicAr}',
        count: 10,
        cacheKey: ck,
        prompt: journeyTestPrompt(lv, u),
        onResult: done,
      ));
  }
  closed = true;
}

// ------------------------------------------------------------------ بطاقة رحلتي (الرئيسية والتعلّم)
class JourneyCard extends StatefulWidget {
  const JourneyCard({super.key});
  @override
  State<JourneyCard> createState() => _JourneyCardState();
}

class _JourneyCardState extends State<JourneyCard> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    // جهّز الدرس القادم في الخلفية من الآن
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) prefetchJourney(AppScope.read(context));
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final lv = _lv(s);
    final p = s.journey;
    final nx = nextStep(p, lv);
    final units = journeyUnits[lv] ?? const [];
    final prog = levelProgress(p, lv);
    final weeks = weeksLeft(p, lv, planMinutes(s), planDays(s));
    final label = nx == null ? (examPassed(p, lv) ? 'أنهيت المستوى 🎉' : 'اختبار نهاية المستوى') : '${journeySteps[nx.$2].$3} ${journeySteps[nx.$2].$2}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(colors: [Color(0xFF7C5CFF), Color(0xFFFF5FA8)]),
        boxShadow: [BoxShadow(color: const Color(0xFF7C5CFF).withValues(alpha: 0.3), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Text('🧭', style: TextStyle(fontSize: 30)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('رحلتي · ${levelAr[lv] ?? lv}', style: display(19, color: Colors.white)),
              Tx(nx == null ? 'كل الوحدات مكتملة' : 'الوحدة ${nx.$1 + 1} من ${units.length}: ${units[nx.$1].topicAr}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
          Text('${(prog * 100).round()}%', style: display(22, color: Colors.white)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: prog),
            duration: const Duration(milliseconds: 900),
            builder: (context, v, _) => LinearProgressIndicator(value: v, minHeight: 10, backgroundColor: Colors.white24, color: Colors.white),
          ),
        ),
        const SizedBox(height: 6),
        Tx(weeks.isFinite ? 'بخطتك (${planMinutes(s)} دقيقة × ${planDays(s)} أيام) تنهي المستوى في نحو ${math.max(1, weeks.ceil())} أسبوع' : '',
            style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: AnimatedBuilder(
              animation: a,
              builder: (context, child) => Transform.scale(scale: 1 + a.value * 0.03, child: child),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: MC.violet, minimumSize: const Size.fromHeight(50)),
                onPressed: () {
                  if (nx == null) {
                    openPage(context, 'رحلتي', const JourneyScreen());
                  } else {
                    runJourneyStep(context, lv, nx.$1, nx.$2);
                  }
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: Tx('ابدأ: $label', maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white24, minimumSize: const Size(50, 50)),
            tooltip: 'خطة اليوم',
            onPressed: () => openPage(context, 'خطة اليوم', const DailyPlanScreen()),
            icon: const Icon(Icons.today_rounded, color: Colors.white),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white24, minimumSize: const Size(50, 50)),
            tooltip: 'خريطة الرحلة',
            onPressed: () => openPage(context, 'رحلتي', const JourneyScreen()),
            icon: const Icon(Icons.map_rounded, color: Colors.white),
          ),
        ]),
      ]),
    );
  }
}

// ------------------------------------------------------------------ خريطة الرحلة
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});
  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> with SingleTickerProviderStateMixin {
  String? view;
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final mine = _lv(s);
    final lv = view ?? mine;
    final p = s.journey;
    final units = journeyUnits[lv] ?? const [];
    final nx = nextStep(p, lv);
    final allDone = nx == null;
    return PageBody(children: [
      // اختيار المستوى
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final l in levelOrder)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ChoiceChip(
                avatar: l == mine ? const Icon(Icons.flag_rounded, size: 16) : (levelOrder.indexOf(l) < levelOrder.indexOf(mine) ? const Icon(Icons.check_rounded, size: 16) : null),
                label: Text(levelAr[l] ?? l),
                selected: lv == l,
                onSelected: (_) => setState(() => view = l),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFF1E9FF), Color(0xFFFFE6F2)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('${levelAr[lv] ?? lv}${lv == mine ? ' · مستواك الحالي' : ''}', style: display(19)),
          const SizedBox(height: 4),
          Tx('🎯 في نهاية هذا المستوى: ${levelGoalAr[lv] ?? ''}', style: const TextStyle(height: 1.6)),
          const SizedBox(height: 8),
          Tx('كيف تمشي؟ ابدأ من الوحدة الأولى، وفي كل وحدة ٧ خطوات بالترتيب: كلمات ← قاعدة ← استماع ← قراءة ← محادثة ← كتابة ← اختبار. '
              'تنجح في الاختبار ($journeyPass٪) فتنفتح الوحدة التالية، وبعد الوحدات الثماني اختبار نهاية المستوى ثم المستوى التالي.',
              style: const TextStyle(color: MC.body, fontSize: 13, height: 1.6)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: levelProgress(p, lv), minHeight: 10, backgroundColor: Colors.white, color: MC.violet),
              ),
            ),
            const SizedBox(width: 8),
            Tx('باقي نحو ${(remainingMinutes(p, lv) / 60).toStringAsFixed(1)} ساعة', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
          ]),
        ]),
      ),
      if (lv != mine && levelOrder.indexOf(lv) > levelOrder.indexOf(mine))
        const Panel(color: MC.goldPale, padding: EdgeInsets.all(12), child: Tx('هذا مستوى أعلى من مستواك. تستطيع تصفّحه، لكن الأفضل أن تنهي مستواك أولًا.')),
      const SizedBox(height: 12),
      for (final (u, unit) in units.indexed) _unitNode(context, s, lv, u, unit, nx),
      _examNode(context, s, lv, allDone),
      const SizedBox(height: 20),
    ]);
  }

  Widget _unitNode(BuildContext context, AppState s, String lv, int u, JUnit unit, (int, int)? nx) {
    final p = s.journey;
    final open = unitOpen(p, lv, u);
    final done = unitDone(p, lv, u);
    final current = nx != null && nx.$1 == u;
    final k = unitStepsDone(p, lv, u);
    final left = u.isEven;
    final node = AnimatedBuilder(
      animation: pulse,
      builder: (context, child) => Transform.scale(scale: current ? 1 + pulse.value * 0.08 : 1, child: child),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: done
              ? const LinearGradient(colors: [Color(0xFF22B07D), Color(0xFF14A3B8)])
              : current
                  ? const LinearGradient(colors: [Color(0xFF7C5CFF), Color(0xFFFF5FA8)])
                  : null,
          color: open ? null : const Color(0xFFE6E4EE),
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Text(done ? '✓' : (open ? '${u + 1}' : '🔒'), style: display(done || open ? 24 : 20, color: done || current ? Colors.white : MC.muted)),
      ),
    );
    final card = Expanded(
      child: Material(
        color: open ? Colors.white : const Color(0xFFF6F5FA),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: open ? () => openPage(context, unit.topicAr, UnitScreen(level: lv, unit: u)) : () => snack(context, 'أكمل اختبار الوحدة السابقة أولًا لتفتح هذه.'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('الوحدة ${u + 1}: ${unit.topicAr}', style: const TextStyle(fontWeight: FontWeight.w900)),
              Text(unit.topicEn, textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted, fontSize: 12)),
              Tx('🧩 ${unit.grammarAr}', style: const TextStyle(fontSize: 12.5)),
              const SizedBox(height: 6),
              Row(children: [
                for (var i = 0; i < journeySteps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(left: 3),
                    child: Icon(i < k ? Icons.circle : Icons.circle_outlined, size: 10, color: i < k ? _stepColors[i] : MC.line),
                  ),
                const SizedBox(width: 6),
                Text('$k/${journeySteps.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                if (current) ...[const Spacer(), const Tx('أنت هنا', style: TextStyle(color: MC.coral, fontWeight: FontWeight.w900, fontSize: 12))],
              ]),
            ]),
          ),
        ),
      ),
    );
    return Column(children: [
      Row(children: left ? [node, const SizedBox(width: 10), card] : [card, const SizedBox(width: 10), node]),
      Align(
        alignment: left ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Container(width: 4, height: 22, decoration: BoxDecoration(color: done ? MC.teal : MC.line, borderRadius: BorderRadius.circular(2))),
        ),
      ),
    ]);
  }

  Widget _examNode(BuildContext context, AppState s, String lv, bool allDone) {
    final passed = examPassed(s.journey, lv);
    final score = s.journey[examKey(lv)];
    return Material(
      color: allDone ? MC.goldPale : const Color(0xFFF6F5FA),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: allDone ? () => openPage(context, 'اختبار نهاية المستوى', LevelExamScreen(level: lv)) : () => snack(context, 'يُفتح بعد إنهاء الوحدات الثماني.'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Text(passed ? '🏆' : (allDone ? '🎓' : '🔒'), style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('اختبار نهاية المستوى', style: display(17)),
                Tx(passed ? 'نجحت بدرجة $score٪ — انتقلت إلى المستوى التالي' : '٢٠ سؤالًا من كل الوحدات · النجاح $journeyPass٪ ← المستوى التالي + شهادة',
                    style: const TextStyle(color: MC.body, fontSize: 13)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// لوحة «المرحلة التالية»: تُغلق الصفحة الحالية وتفتح الخطوة/الوحدة/المستوى التالي مباشرة
Future<void> showNextStepSheet(BuildContext context, VoidCallback closeStep, String lv, {required String done}) {
  final s = AppScope.read(context);
  final nx = nextStep(s.journey, lv);
  final examPassed = (s.journey[examKey(lv)] ?? -1) >= journeyPass;
  final nl = nextLevel(lv);
  final String label, what;
  final IconData icon;
  if (nx != null) {
    final (u, i) = nx;
    final unit = journeyUnits[lv]![u];
    final st = journeySteps[i];
    final newUnit = i == 0;
    label = newUnit ? 'ابدأ الوحدة التالية' : 'الخطوة التالية';
    what = newUnit ? 'الوحدة ${u + 1}: ${unit.topicAr}' : '${st.$3} ${st.$2} · ${unit.topicAr}';
    icon = newUnit ? Icons.skip_next_rounded : Icons.arrow_back_rounded;
  } else if (!examPassed) {
    label = 'اختبار نهاية المستوى';
    what = 'أنهيت كل وحدات ${levelAr[lv] ?? lv}! بقي الاختبار النهائي';
    icon = Icons.workspace_premium_rounded;
  } else if (nl != null) {
    label = 'ابدأ المستوى التالي';
    what = levelAr[nl] ?? nl;
    icon = Icons.rocket_launch_rounded;
  } else {
    label = 'رحلتي';
    what = 'أنهيت كل المستويات 🎉';
    icon = Icons.map_rounded;
  }
  Future<void> go() async {
    closeStep(); // يغلق صفحة الخطوة المنتهية (إن كانت ما زالت مفتوحة)
    if (!context.mounted) return;
    if (nx != null) {
      await runJourneyStep(context, lv, nx.$1, nx.$2);
    } else if (!examPassed) {
      await openPage(context, 'اختبار نهاية المستوى', LevelExamScreen(level: lv));
    } else if (nl != null) {
      final n2 = nextStep(AppScope.read(context).journey, nl);
      if (n2 != null) await runJourneyStep(context, nl, n2.$1, n2.$2);
    }
  }

  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: Text('🎉', style: TextStyle(fontSize: 44))),
          Tx('أحسنت! $done', textAlign: TextAlign.center, style: display(18)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: MC.tealSoft, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              const Tx('التالي في رحلتك', style: TextStyle(color: MC.muted, fontSize: 12.5)),
              const SizedBox(height: 2),
              Tx(what, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
            ]),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: label,
            icon: icon,
            height: 54,
            onPressed: () {
              Navigator.pop(c);
              go();
            },
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Tx('أبقى هنا الآن')),
        ]),
      ),
    ),
  );
}

// ------------------------------------------------------------------ شاشة الوحدة
class UnitScreen extends StatelessWidget {
  final String level;
  final int unit;
  const UnitScreen({super.key, required this.level, required this.unit});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.journey;
    final u = journeyUnits[level]![unit];
    final total = journeySteps.fold<int>(0, (a, b) => a + b.$4);
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFE0F7F1), Color(0xFFF1E9FF)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('الوحدة ${unit + 1}: ${u.topicAr}', style: display(20)),
          Text(u.topicEn, textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted)),
          const SizedBox(height: 6),
          Tx('🧩 القاعدة: ${u.grammarAr} (${u.grammarEn})'),
          Tx('⏱️ الوحدة كلها نحو $total دقيقة؛ تستطيع تقسيمها على يومين أو ثلاثة.', style: const TextStyle(color: MC.body, fontSize: 13)),
        ]),
      ),
      const SizedBox(height: 10),
      for (final (i, st) in journeySteps.indexed)
        Builder(builder: (context) {
          final done = stepDone(p, level, unit, st.$1);
          final open = stepOpen(p, level, unit, i);
          final sc = p[stepKey(level, unit, st.$1)];
          final failed = st.$1 == 'test' && sc != null && sc < journeyPass;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: done ? MC.tealSoft : (open ? Colors.white : const Color(0xFFF6F5FA)),
              borderRadius: BorderRadius.circular(20),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: CircleAvatar(
                  radius: 22,
                  backgroundColor: open ? _stepColors[i].withValues(alpha: 0.18) : const Color(0xFFE6E4EE),
                  child: Text(open ? st.$3 : '🔒', style: const TextStyle(fontSize: 22)),
                ),
                title: Tx('${i + 1}. ${st.$2}', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Tx(done
                    ? 'منجزة ✓${sc != null && sc > 0 ? ' · $sc٪' : ''}'
                    : failed
                        ? 'درجتك $sc٪ — أعد المحاولة'
                        : '${st.$4} دقائق'),
                trailing: open ? Icon(done ? Icons.replay_rounded : Icons.play_circle_fill_rounded, color: _stepColors[i], size: 32) : null,
                onTap: open ? () => runJourneyStep(context, level, unit, i) : () => snack(context, 'أنهِ الخطوة السابقة أولًا.'),
              ),
            ),
          );
        }),
    ]);
  }
}

// ------------------------------------------------------------------ اختبار (وحدة أو مستوى)
class JourneyQuizScreen extends StatefulWidget {
  final String title, prompt;
  final int count;
  final void Function(int pct) onResult;
  final String? cacheKey;
  const JourneyQuizScreen({super.key, required this.title, required this.prompt, required this.count, required this.onResult, this.cacheKey});
  @override
  State<JourneyQuizScreen> createState() => _JourneyQuizScreenState();
}

class _JourneyQuizScreenState extends State<JourneyQuizScreen> {
  List<Map> qs = [];
  int i = 0, right = 0;
  int? pick;
  bool busy = true, finished = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final ck = widget.cacheKey;
      dynamic r;
      if (ck != null && s.cache[ck] != null) {
        try {
          r = jsonDecode(s.cache[ck]!);
        } catch (_) {}
      }
      r ??= await (labInFlight[ck] ?? AiService(s.settings).askJson('${widget.prompt}\n$_quizJson'));
      if (ck != null && r is Map) s.putCache(ck, jsonEncode(r));
      if (r is Map) qs = (r['questions'] as List? ?? const []).whereType<Map>().take(widget.count).toList();
      if (qs.isEmpty) err = 'لم يصل الاختبار. حاول مرة أخرى.';
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _answer(int k) {
    setState(() {
      pick = k;
      if (k == answerIndex(qs[i])) right++;
    });
  }

  void _next() {
    if (i + 1 >= qs.length) {
      final pct = (right * 100 / qs.length).round();
      setState(() => finished = true);
      widget.onResult(pct);
      AppScope.read(context).addXp(pct >= journeyPass ? 15 : 5);
      return;
    }
    setState(() {
      i++;
      pick = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (busy) return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(), SizedBox(height: 12), Tx('سُهيل يجهّز الاختبار…')]));
    if (err.isNotEmpty) return PageBody(children: [ErrorText(err), FilledButton(onPressed: _load, child: const Tx('أعد المحاولة'))]);
    if (finished) {
      final pct = (right * 100 / qs.length).round();
      final ok = pct >= journeyPass;
      return PageBody(children: [
        SizedBox(
          height: 260,
          child: Stack(alignment: Alignment.center, children: [
            if (ok) const Positioned.fill(child: Confetti()),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(ok ? '🏆' : '💪', style: const TextStyle(fontSize: 80)),
              Text('$pct%', style: display(44, color: ok ? MC.teal : MC.coral)),
              Tx(ok ? 'نجحت! ✓' : 'تحتاج $journeyPass٪ للنجاح — راجع ثم أعد المحاولة', textAlign: TextAlign.center, style: display(17)),
            ]),
          ]),
        ),
        GradientButton(label: 'رجوع إلى رحلتي', icon: Icons.map_rounded, onPressed: () => Navigator.pop(context)),
      ]);
    }
    final q = qs[i];
    final ans = answerIndex(q);
    return PageBody(children: [
      Tx(widget.title, style: display(17)),
      const SizedBox(height: 6),
      ClipRRect(borderRadius: BorderRadius.circular(99), child: LinearProgressIndicator(value: (i + 1) / qs.length, minHeight: 8, backgroundColor: MC.line, color: MC.violet)),
      const SizedBox(height: 6),
      Tx('السؤال ${i + 1} من ${qs.length}', style: const TextStyle(color: MC.muted)),
      const SizedBox(height: 10),
      Panel(child: En('${q['q']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, height: 1.5))),
      for (final (k, o) in (q['options'] as List? ?? const []).indexed)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              alignment: AlignmentDirectional.centerStart,
              backgroundColor: pick == null ? null : (k == ans ? MC.teal.withValues(alpha: 0.15) : (pick == k ? MC.coral.withValues(alpha: 0.12) : null)),
            ),
            onPressed: pick != null ? null : () => _answer(k),
            child: En('$o', style: const TextStyle(fontSize: 15.5)),
          ),
        ),
      if (pick != null) ...[
        if ('${q['why_ar'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('💡 ${q['why_ar']}', style: const TextStyle(color: MC.body))),
        const SizedBox(height: 10),
        GradientButton(label: i + 1 >= qs.length ? 'النتيجة' : 'التالي', icon: Icons.arrow_back_rounded, onPressed: _next),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ اختبار نهاية المستوى
class LevelExamScreen extends StatelessWidget {
  final String level;
  const LevelExamScreen({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final units = journeyUnits[level] ?? const [];
    return JourneyQuizScreen(
      title: 'اختبار نهاية ${levelAr[level] ?? level}',
      count: 20,
      prompt: 'Write an end-of-level exam for an Arab learner at CEFR ${level.toUpperCase()}: 20 multiple-choice questions covering these topics and grammar points: '
          '${units.map((u) => '${u.topicEn} (${u.grammarEn})').join('; ')}. Mix vocabulary, grammar, short reading lines and everyday responses. 3–4 options each.',
      onResult: (pct) {
        final s = AppScope.read(context);
        s.journeyDone(examKey(level), pct);
        if (pct >= journeyPass) {
          final nx = nextLevel(level);
          if (nx != null && (s.profile?.level ?? level) == level) {
            s.saveProfile((s.profile ?? Profile()).copy()..level = nx);
          }
          Voice.I.say('Congratulations! You passed the level.');
          showDialog(
            context: context,
            builder: (c) => AlertDialog(
              title: Tx('مبروك! أنهيت ${levelAr[level] ?? level} 🎓'),
              content: Tx(nx == null ? 'وصلت إلى أعلى مستوى. أنت رائع!' : 'انتقلت إلى ${levelAr[nx]}. تستطيع الآن إصدار شهادتك.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(c), child: const Tx('لاحقًا')),
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(c);
                    openPage(context, 'الشهادات', const CertificatesScreen());
                  },
                  child: const Tx('شهادتي'),
                ),
                if (nx != null)
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(c);
                      final n2 = nextStep(AppScope.read(context).journey, nx);
                      final nav = Navigator.of(context);
                      final host = nav.context; // سياق ثابت بعد إغلاق صفحة الاختبار
                      nav.pop(); // يغلق صفحة الاختبار
                      if (n2 != null) runJourneyStep(host, nx, n2.$1, n2.$2);
                    },
                    child: const Tx('المستوى التالي'),
                  ),
              ],
            ),
          );
        }
      },
    );
  }
}

// ------------------------------------------------------------------ خطوة الكتابة
class JourneyWriteScreen extends StatefulWidget {
  final String level;
  final JUnit unit;
  final void Function(int score) onScore;
  const JourneyWriteScreen({super.key, required this.level, required this.unit, required this.onScore});
  @override
  State<JourneyWriteScreen> createState() => _JourneyWriteScreenState();
}

class _JourneyWriteScreenState extends State<JourneyWriteScreen> {
  final ctrl = TextEditingController();
  bool busy = false;
  String err = '';
  Map? res;

  int get target => {'pa1': 15, 'a1': 30, 'a2': 50, 'b1': 90, 'b2': 140, 'c1': 180, 'c2': 220}[widget.level] ?? 60;
  int get words => ctrl.text.trim().isEmpty ? 0 : ctrl.text.trim().split(RegExp(r'\s+')).length;

  Future<void> _check() async {
    if (words < (target * 0.5)) {
      setState(() => err = 'اكتب ${(target * 0.5).round()} كلمة على الأقل.');
      return;
    }
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson('''Correct this short text by an Arab learner at CEFR ${widget.level.toUpperCase()}. Task: write about "${widget.unit.topicEn}" using "${widget.unit.grammarEn}".
Text: """${ctrl.text.trim()}"""
Return ONLY JSON: {"score":0-100,"corrected":"the full text corrected","fixes":[{"you":"","better":"","why_ar":""}],"good_ar":"what they did well, in Modern Standard Arabic","grammar_used":true}''');
      if (r is Map) {
        res = r;
        final sc = (r['score'] as num?)?.round() ?? 60;
        s.logSkill('write', sc, 'journey');
        s.addXp(6);
        widget.onScore(sc);
      }
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        Panel(
          color: MC.tealSoft,
          child: Tx('✍️ اكتب نحو $target كلمة عن «${widget.unit.topicAr}»، واستعمل قاعدة الوحدة: ${widget.unit.grammarAr}.'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          minLines: 6,
          maxLines: 14,
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        Align(alignment: AlignmentDirectional.centerEnd, child: Tx('$words / $target كلمة', style: TextStyle(color: words >= target ? MC.teal : MC.muted, fontWeight: FontWeight.w800))),
        const SizedBox(height: 6),
        GradientButton(label: busy ? 'سُهيل يصحّح…' : 'صحّح كتابتي', icon: Icons.spellcheck_rounded, onPressed: busy ? null : _check),
        ErrorText(err),
        if (res != null)
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tx('الدرجة: ${res!['score']}٪', style: display(19)),
              Text('${res!['good_ar'] ?? ''}', style: const TextStyle(height: 1.6)),
              const SizedBox(height: 6),
              for (final f in (res!['fixes'] as List? ?? const []).whereType<Map>())
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    En('✗ ${f['you']}', style: const TextStyle(color: MC.coral, decoration: TextDecoration.lineThrough)),
                    En('✓ ${f['better']}', style: const TextStyle(color: MC.teal, fontWeight: FontWeight.w800)),
                    Text('${f['why_ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 13)),
                  ]),
                ),
              const Divider(),
              En('${res!['corrected'] ?? ''}', style: const TextStyle(height: 1.6)),
            ]),
          ),
      ]);
}

// ------------------------------------------------------------------ خطة اليوم
class DailyPlanScreen extends StatelessWidget {
  const DailyPlanScreen({super.key});

  static const _weakAr = {'vocab': 'المفردات', 'grammar': 'القواعد', 'listen': 'الاستماع', 'speak': 'المحادثة', 'read': 'القراءة', 'write': 'الكتابة'};

  void _open(BuildContext context, PlanItem it, AppState s) {
    final lv = _lv(s);
    switch (it.kind) {
      case 'review':
        openPage(context, 'المراجعة', const ReviewScreen());
      case 'step':
        runJourneyStep(context, lv, it.unit, it.step);
      case 'exam':
        openPage(context, 'اختبار نهاية المستوى', LevelExamScreen(level: lv));
      case 'fun':
        openPage(context, 'مدينة الألعاب', const FunPark());
      case 'practice':
        final Widget page = switch (s.weakestSkill) {
          'listen' => const ListenScreen(),
          'read' => const ReadingLabScreen(),
          'write' => const WriteScreen(),
          'speak' => const SpeakScreen(),
          'grammar' => const GrammarScreen(),
          _ => const VocabScreen(),
        };
        openPage(context, it.title, page);
    }
    s.putCache('plan:${dayKey()}:${it.id}', '1');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final lv = _lv(s);
    final mins = planMinutes(s), days = planDays(s);
    final plan = dailyPlan(s.journey, lv, mins, dueWords: s.dueWords().length, weakAr: _weakAr[s.weakestSkill] ?? '');
    final weeks = weeksLeft(s.journey, lv, mins, days);
    final finish = weeks.isFinite ? DateTime.now().add(Duration(days: (weeks * 7).ceil())) : null;
    final starts = <int>[];
    var acc = 0;
    for (final it in plan) {
      starts.add(acc);
      acc += it.minutes;
    }
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFFFF1C9), Color(0xFFFFE3F1)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('🗓️ نظّم وقتك', style: display(19)),
          const SizedBox(height: 6),
          const Tx('كم دقيقة تستطيع يوميًا؟'),
          Wrap(spacing: 6, children: [
            for (final m in const [15, 30, 45, 60]) ChoiceChip(label: Tx('$m دقيقة'), selected: mins == m, onSelected: (_) => s.setJourneyCfg('min', m)),
          ]),
          const SizedBox(height: 6),
          const Tx('كم يومًا في الأسبوع؟'),
          Wrap(spacing: 6, children: [
            for (final d in const [3, 4, 5, 6, 7]) ChoiceChip(label: Tx('$d أيام'), selected: days == d, onSelected: (_) => s.setJourneyCfg('days', d)),
          ]),
          const SizedBox(height: 8),
          if (finish != null)
            Tx('📅 بهذه الخطة تنهي ${levelAr[lv] ?? lv} تقريبًا في ${finish.day}/${finish.month}/${finish.year} (نحو ${math.max(1, weeks.ceil())} أسبوع).',
                style: const TextStyle(fontWeight: FontWeight.w800, height: 1.6)),
        ]),
      ),
      const SizedBox(height: 12),
      Tx('جلسة اليوم بالترتيب (${plan.fold<int>(0, (a, b) => a + b.minutes)} دقيقة)', style: display(17)),
      const SizedBox(height: 4),
      const Muted('ابدأ من الأعلى وانتهِ في الأسفل. ما يُنجز يُعلَّم تلقائيًا.'),
      const SizedBox(height: 8),
      for (final (i, it) in plan.indexed)
        Builder(builder: (context) {
          final from = starts[i];
          final checked = s.cache['plan:${dayKey()}:${it.id}'] != null ||
              (it.kind == 'step' && stepDone(s.journey, lv, it.unit, journeySteps[it.step].$1));
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Column(children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: checked ? MC.teal : MC.violet),
                child: checked ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
              if (i < plan.length - 1) Container(width: 3, height: 54, color: MC.line),
            ]),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: checked ? MC.tealSoft : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: ListTile(
                    leading: AnimatedEmoji(it.emoji, size: 26),
                    title: Tx(it.title, style: TextStyle(fontWeight: FontWeight.w800, decoration: checked ? TextDecoration.lineThrough : null)),
                    subtitle: Tx('الدقيقة $from ← ${from + it.minutes} · ${it.minutes} د'),
                    trailing: Icon(Icons.play_circle_fill_rounded, color: checked ? MC.teal : MC.violet, size: 30),
                    onTap: () => _open(context, it, s),
                  ),
                ),
              ),
            ),
          ]);
        }),
      const SizedBox(height: 6),
      const Panel(
        color: MC.goldPale,
        padding: EdgeInsets.all(12),
        child: Tx('💡 قاعدة ذهبية: الانتظام أهم من الطول. جلسة ١٥ دقيقة كل يوم أفضل من ساعتين مرة في الأسبوع. اختر ساعة ثابتة وفعّل التذكير من الإعدادات.'),
      ),
    ]);
  }
}
