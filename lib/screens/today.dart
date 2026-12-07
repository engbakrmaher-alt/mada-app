import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../placement_data.dart';
import '../sections.dart';
import 'journey.dart' show JourneyCard;
import 'calendar.dart';
import 'events.dart';
import 'daily.dart';
import 'grammar.dart';
import 'listen.dart';
import 'practice.dart';
import 'vocab.dart';
import 'speak.dart';
import 'stories.dart';
import 'focus.dart';
import '../word_of_day.dart';
import 'motivation_widgets.dart';
import '../voice.dart';
import 'intro_video.dart';
import 'progress.dart';
import 'tests.dart';
import 'words.dart';
import 'write.dart';

class TodayScreen extends StatefulWidget {
  final void Function(int) onGo;
  const TodayScreen({super.key, required this.onGo});
  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

/// أسماء الأنشطة في سجل الدرجات
const activityAr = {
  'email': 'رسالة عمل',
  'ielts2': 'الآيلتس · الكتابة',
  'free': 'كتابة حرة',
  'speak': 'المحادثة',
  'listen': 'الاستماع',
  'pron': 'النطق',
  'ielts_sp2': 'الآيلتس · المحادثة',
  'story': 'كتابة بعد قصة',
  'cover': 'خطاب تقديم',
  'cv': 'سيرة ذاتية',
  'message': 'رسالة قصيرة',
  'summary': 'التلخيص',
  'summary_listen': 'التلخيص بالاستماع',
  'selfcheck': 'تقييم ذاتي للمحادثة',
  'film': 'فيلم قصير',
  'reading': 'القراءة',
};

/// هدف النقاط الأسبوعي
const weeklyGoal = 150;

class _TodayScreenState extends State<TodayScreen> {
  late bool tour = !AppScope.read(context).cache.containsKey('tour_seen');

  @override
  void initState() {
    super.initState();
    // الجولة التعريفية تظهر مرة واحدة فقط
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).putCache('tour_seen', '1');
    });
  }

  static const tourLines = [
    Line('sohail', 'أهلًا بك! أنا سُهيل، رفيقك في رحلتك مع الإنجليزية.', arm: -20),
    Line('sohail', 'هنا تقدّمك اليوم في المهام الثلاث.', arm: -75, target: 'hero'),
    Line('sohail', 'ابدأ مهمتك التالية الآن، لتحصل على ختم اليوم.', arm: -45, target: 'next'),
  ];

  Widget _glow(bool on, Widget child) => AnimatedScale(
        scale: on ? 1.02 : 1,
        duration: const Duration(milliseconds: 400),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: on
                ? [
                    const BoxShadow(color: MC.goldLight, spreadRadius: 3),
                    BoxShadow(color: MC.goldLight.withValues(alpha: 0.35), spreadRadius: 10, blurRadius: 14),
                  ]
                : const [],
          ),
          child: child,
        ),
      );

  void _open(String mission) {
    switch (mission) {
      case 'words':
        openPage(context, 'كلمات اليوم', const WordsScreen());
      case 'speak':
        openPage(context, 'المحادثة', const SpeakScreen());
      default:
        openPage(context, 'الكتابة', const WriteScreen());
    }
  }

  Widget _page(BuildContext context, AppState s, String target) {
    final done = ['words', 'speak', 'write'].where(s.done).length;
    final next = ['words', 'speak', 'write'].firstWhere((m) => !s.done(m), orElse: () => '');
    final missions = [
      ('words', Icons.menu_book_rounded, 'خمس كلمات جديدة', 'مختارة لمجال عملك', MC.mint),
      ('speak', Icons.forum_rounded, 'محادثة قصيرة', 'أربعة ردود في موقف عملي', MC.teal),
      ('write', Icons.edit_rounded, 'كتابة وتصحيح', 'بريد عمل قصير أو فقرة', MC.coral),
    ];

    // ignore: unused_element
    Widget hero(double h) => _glow(
          target == 'hero',
          Container(
            height: h,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: MS.glow(MC.deep)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(fit: StackFit.expand, children: [
                const DecoratedBox(decoration: BoxDecoration(gradient: MG.ocean)),
                // صورة «تقدّم صغير كل يوم» على الطرف
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  bottom: 0,
                  width: h * 0.85,
                  child: ShaderMask(
                    shaderCallback: (r) => const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Colors.white, Colors.white, Colors.transparent],
                      stops: [0, 0.55, 1],
                    ).createShader(r),
                    blendMode: BlendMode.dstIn,
                    child: KeepColors(child: Image.asset(Img.homeBanner, fit: BoxFit.cover, alignment: Alignment.topCenter)),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Row(children: [
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: Stack(alignment: Alignment.center, children: [
                        CustomPaint(size: const Size(104, 104), painter: _Ring(done / 3)),
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('$done/3', textDirection: TextDirection.ltr, style: display(28, color: Colors.white, weight: FontWeight.w800)),
                          const Tx('مهام', style: TextStyle(color: MC.tealText, fontSize: 12)),
                        ]),
                      ]),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(
                          done == 3
                              ? 'أحسنت! حصلت على ختم اليوم'
                              : (done == 2 ? 'بقيت مهمة واحدة لختم اليوم' : 'أكمل مهامك لتحصل على ختم اليوم'),
                          style: display(19, color: Colors.white, height: 1.4),
                        ),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, runSpacing: 6, children: [
                          Pill(levelAr[s.profile?.level ?? ''] ?? 'حدّد مستواك', icon: Icons.flag_rounded, bg: MC.goldLight, fg: MC.night),
                          Pill('${s.streak} يوم متتالي', icon: Icons.local_fire_department_rounded, bg: Colors.white.withValues(alpha: 0.14), fg: Colors.white),
                        ]),
                        const SizedBox(height: 12),
                        // الهدف الأسبوعي
                        Row(children: [
                          const Tx('هدف الأسبوع', style: TextStyle(color: MC.tealText, fontSize: 12)),
                          const Spacer(),
                          Text('${s.weekXp} / $weeklyGoal', textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: LinearProgressIndicator(
                            value: (s.weekXp / weeklyGoal).clamp(0, 1).toDouble(),
                            minHeight: 8,
                            backgroundColor: Colors.white.withValues(alpha: 0.15),
                            valueColor: const AlwaysStoppedAnimation(MC.mint),
                          ),
                        ),
                      ]),
                    ),
                    SizedBox(width: h * 0.5),
                  ]),
                ),
              ]),
            ),
          ),
        );

    Widget mission((String, IconData, String, String, Color) m) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _glow(
            target == 'next' && next == m.$1,
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => _open(m.$1),
                child: Container(
                  height: 80,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: next == m.$1 ? MC.gold : MC.line, width: next == m.$1 ? 2 : 1),
                  ),
                  child: Row(children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: s.done(m.$1) ? MG.mint : null,
                        color: s.done(m.$1) ? null : m.$5.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(s.done(m.$1) ? Icons.check_rounded : m.$2, color: s.done(m.$1) ? Colors.white : m.$5),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(m.$3, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                        Muted(m.$4, size: 13),
                      ]),
                    ),
                    if (s.done(m.$1))
                      const Pill('مكتملة', bg: MC.mintSoft, fg: MC.ok)
                    else
                      Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: next == m.$1 ? MG.coral : null,
                          color: next == m.$1 ? null : MC.tealSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Tx('ابدأ',
                            style: TextStyle(
                                color: next == m.$1 ? Colors.white : MC.ink, fontWeight: FontWeight.w700, fontSize: 14)),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        );

    // ignore: unused_local_variable
    final missionsCol = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Tx('مهام اليوم', style: display(17)),
      const SizedBox(height: 10),
      for (final m in missions) mission(m),
    ]);

    final recent = s.history.reversed.take(3).toList();
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 900;
      Widget pair(Widget a, Widget b) => wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: a),
              const SizedBox(width: 16),
              Expanded(child: b),
            ])
          : Column(children: [a, const SizedBox(height: 14), b]);
      return PageBody(padding: const EdgeInsets.fromLTRB(20, 8, 20, 170), children: [
        _CandyHero(s: s, wide: wide),
        const SizedBox(height: 14),
        const JourneyCard(),
        const SizedBox(height: 14),
        _WordOfDay(s: s),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) => c.maxWidth >= 760
              ? const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: GrowthTreeCard()),
                  SizedBox(width: 14),
                  Expanded(child: MonthChallengeCard()),
                ])
              : const Column(children: [GrowthTreeCard(), SizedBox(height: 14), MonthChallengeCard()]),
        ),
        const SizedBox(height: 18),
        const _Suggest(),
        const SizedBox(height: 18),
        _Capsules(wide: wide),
        const SizedBox(height: 18),
        _Dash(wide: wide, s: s, missions: missions, next: next, onMission: _open, onGo: widget.onGo, target: target),
        const SizedBox(height: 14),
        // بحث سريع في القاموس
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => widget.onGo(3),
            child: Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: MC.line)),
              child: Row(children: [
                const Icon(Icons.search_rounded, color: MC.teal),
                const SizedBox(width: 10),
                const Expanded(child: Tx('ابحث عن كلمة، أو ترجم جملة، أو صوّر شيئًا…', style: TextStyle(color: MC.muted))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: MC.tealSoft, borderRadius: BorderRadius.circular(99)),
                  child: const Tx('القاموس', style: TextStyle(color: MC.teal, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 20),
        pair(const WordOfDayCard(), const ChallengeCard()),
        const SizedBox(height: 24),
        const SectionTitle('اختصارات'),
        SectionGrid(homeSections(context)),
        const SizedBox(height: 24),
        SectionTitle('آخر نشاط', action: 'تقاريري', onAction: () => widget.onGo(4)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: MS.soft),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Muted('ابدأ أول مهمة اليوم، وسيظهر نشاطك هنا.'),
              ),
            for (final (k, h) in recent.indexed)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(border: k == recent.length - 1 ? null : const Border(bottom: BorderSide(color: MC.line))),
                child: Row(children: [
                  const Icon(Icons.task_alt_rounded, color: MC.mint, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(activityAr['${h['type']}'] ?? '${h['type']}', style: const TextStyle(fontWeight: FontWeight.w600))),
                  Text('${h['d'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 12)),
                  const SizedBox(width: 10),
                  Pill('${h['score'] ?? ''}', bg: MC.tealSoft, fg: MC.teal),
                ]),
              ),
          ]),
        ),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (!tour) return _page(context, s, '');
    return Dialogue(
      lines: tourLines,
      builder: (context, line, typed, talking, i) => Stack(children: [
        _page(context, s, line.target),
        Positioned(
          left: 6,
          right: 14,
          bottom: 8,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Sohail(size: 100, arm: line.arm, talking: talking),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 34),
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: Stack(clipBehavior: Clip.none, children: [
                      SpeechBubble(text: typed, count: tourLines.length, index: i),
                      Positioned(
                        top: -10,
                        left: -10,
                        child: IconButton.filled(
                          tooltip: 'إخفاء',
                          iconSize: 16,
                          style: IconButton.styleFrom(backgroundColor: MC.ink, minimumSize: const Size(30, 30)),
                          onPressed: () => setState(() => tour = false),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Ring extends CustomPainter {
  final double f;
  _Ring(this.f);
  @override
  void paint(Canvas canvas, Size size) {
    const w = 10.0;
    final r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * math.pi, false, p..color = Colors.white.withValues(alpha: 0.16));
    if (f > 0) canvas.drawArc(r, -math.pi / 2, 2 * math.pi * f, false, p..color = MC.goldLight);
  }

  @override
  bool shouldRepaint(_Ring old) => old.f != f;
}


// =====================================================================
// لوحة المتابعة بطابع بطاقات بيضاء: تابع التعلّم · المستوى · النشاط · المهام
// =====================================================================
class _Dash extends StatelessWidget {
  final bool wide;
  final AppState s;
  final List<(String, IconData, String, String, Color)> missions;
  final String next, target;
  final void Function(String) onMission;
  final void Function(int) onGo;
  const _Dash({
    required this.wide,
    required this.s,
    required this.missions,
    required this.next,
    required this.onMission,
    required this.onGo,
    required this.target,
  });

  static const purple = MC.teal;

  Widget _card({required Widget child, Color? color, Gradient? gradient}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? Colors.white) : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(30),
          boxShadow: MS.soft,
        ),
        child: child,
      );

  Widget _head(String t, {IconData? icon, Color c = MC.ink}) => Row(children: [
        Expanded(child: Text(t, style: TextStyle(fontWeight: FontWeight.w800, color: c, fontSize: 14.5))),
        if (icon != null) Icon(icon, size: 18, color: c.withValues(alpha: 0.6)),
      ]);

  @override
  Widget build(BuildContext context) {
    final lvl = s.profile?.level ?? 'b1';
    final g = grammarLevels.firstWhere((l) => l.$1 == ({'pa1': 'a2', 'a1': 'a2', 'c2': 'c1'}[lvl] ?? lvl),
        orElse: () => grammarLevels[1]);
    final lesson = g.$3.firstWhere((l) => !s.doneLessons.contains(l.id), orElse: () => g.$3.first);
    final gDone = g.$3.where((l) => s.doneLessons.contains(l.id)).length;
    final hist = <String, int>{};
    for (final h in s.history) {
      hist['${h['type']}'] = (hist['${h['type']}'] ?? 0) + 1;
    }
    double bar(int n) => (n / 10).clamp(0.04, 1).toDouble();
    final skills = [
      ('المحادثة', bar((hist['speak'] ?? 0) + (hist['ielts_sp2'] ?? 0)), MC.mint),
      ('الكتابة', bar((hist['email'] ?? 0) + (hist['free'] ?? 0) + (hist['ielts2'] ?? 0)), MC.peach),
      ('الاستماع', bar(hist['listen'] ?? 0), MC.teal),
      ('القواعد', bar(s.doneLessons.length), purple),
    ];
    final days = s.lastDays(7);
    final code = (levelAr[lvl] ?? 'B1').split('(').last.replaceAll(')', '');
    final done = missions.where((m) => s.done(m.$1)).length;

    // 1) تابع التعلّم
    final course = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _head('تابع التعلّم', icon: Icons.open_in_new_rounded),
        const SizedBox(height: 12),
        Material(
          color: purple,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => openPage(context, lesson.ar, GrammarLessonScreen(lesson: lesson)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: MC.gold, borderRadius: BorderRadius.circular(99)),
                    child: const Tx('جديد', style: TextStyle(color: MC.night, fontSize: 10.5, fontWeight: FontWeight.w800)),
                  ),
                  const Spacer(),
                  const Icon(Icons.play_circle_fill_rounded, color: Colors.white),
                ]),
                const SizedBox(height: 8),
                Text(lesson.ar, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                Text(lesson.en, textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: gDone / g.$3.length,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(MC.gold),
                  ),
                ),
                const SizedBox(height: 4),
                Text('$gDone/${g.$3.length} · ${g.$2.split(' · ').first}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final r in [
          ('مركز المفردات', Icons.style_rounded, () => openPage(context, 'مركز المفردات', const VocabScreen())),
          ('مختبر الاستماع', Icons.headphones_rounded, () => openPage(context, 'مختبر الاستماع', const ListenScreen())),
        ])
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: r.$3,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              child: Row(children: [
                Icon(r.$2, size: 18, color: purple),
                const SizedBox(width: 8),
                Expanded(child: Text(r.$1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_left_rounded, size: 18, color: MC.muted),
              ]),
            ),
          ),
      ]),
    );

    // 2) المستوى والمهارات
    final level = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _head('مستواك', icon: Icons.trending_up_rounded),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(code, textDirection: TextDirection.ltr, style: enText(40, color: MC.deep, weight: FontWeight.w800)),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text((levelAr[lvl] ?? '').split(' (').first, style: const TextStyle(color: MC.muted)),
          ),
        ]),
        const SizedBox(height: 8),
        for (final k in skills)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(children: [
              SizedBox(width: 64, child: Text(k.$1, style: const TextStyle(fontSize: 12.5, color: MC.body))),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: LinearProgressIndicator(
                    value: k.$2,
                    minHeight: 8,
                    backgroundColor: MC.bg,
                    valueColor: AlwaysStoppedAnimation(k.$3),
                  ),
                ),
              ),
            ]),
          ),
        TextButton(
          onPressed: () => PracticeScreen.placement(context),
          child: const Tx('أعد اختبار المستوى'),
        ),
      ]),
    );

    // 3) النشاط
    final activity = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _head('النشاط', icon: Icons.bolt_rounded),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${s.xp}', style: display(34, color: MC.deep)),
          const SizedBox(width: 6),
          const Padding(padding: EdgeInsets.only(bottom: 8), child: Tx('نقطة', style: TextStyle(color: MC.muted))),
        ]),
        Text('${s.streak} أيام متتالية · ${s.weekXp}/$weeklyGoal هذا الأسبوع', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(children: [
            for (final d in days)
              Expanded(
                child: Container(
                  height: 30,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: d.$2 > 0 ? purple : MC.bg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: d.$2 > 0 ? const Icon(Icons.check_rounded, color: Colors.white, size: 16) : null,
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => onGo(4),
          icon: const Icon(Icons.bar_chart_rounded),
          label: const Tx('تقاريري'),
        ),
      ]),
    );

    // 4) مهام اليوم
    final tasks = _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _head('مهام اليوم  $done/3', icon: Icons.checklist_rounded),
        const SizedBox(height: 8),
        for (final m in missions)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onMission(m.$1),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              child: Row(children: [
                Icon(s.done(m.$1) ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                    color: s.done(m.$1) ? MC.mint : (next == m.$1 ? MC.gold : MC.muted), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(m.$3,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          decoration: s.done(m.$1) ? TextDecoration.lineThrough : null,
                          color: s.done(m.$1) ? MC.muted : MC.ink)),
                ),
                Icon(m.$2, size: 18, color: m.$5),
              ]),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: MC.coral, minimumSize: const Size(0, 46)),
          onPressed: next.isEmpty ? null : () => onMission(next),
          child: Text(next.isEmpty ? 'أنجزت كل مهام اليوم 🎉' : 'ابدأ المهمة التالية'),
        ),
      ]),
    );

    if (wide) {
      return IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: course),
          const SizedBox(width: 14),
          Expanded(child: level),
          const SizedBox(width: 14),
          Expanded(child: activity),
          const SizedBox(width: 14),
          Expanded(child: tasks),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      tasks,
      const SizedBox(height: 14),
      course,
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: level),
        const SizedBox(width: 12),
        Expanded(child: activity),
      ]),
    ]);
  }
}


// =====================================================================
// 🍬 رأس «غزل البنات»: فقاعتان ملوّنتان، ورحّال يلوّح في المنتصف، وسُهيل فوقه،
// والتحية، وثلاث كبسولات للمستوى والنقاط والكلمات.
// =====================================================================
class _CandyHero extends StatelessWidget {
  final AppState s;
  final bool wide;
  const _CandyHero({required this.s, required this.wide});

  Widget _pill(String v, String l, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
          boxShadow: const [BoxShadow(color: Color(0x33B58CDC), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: v, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
          TextSpan(text: ' $l', style: const TextStyle(color: MC.ink, fontWeight: FontWeight.w600)),
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final name = (s.profile?.name.trim().isNotEmpty ?? false) ? s.profile!.name.trim() : '';
    final lvl = s.profile?.level ?? '';
    final code = (levelAr[lvl] ?? '').split('(').last.replaceAll(')', '');
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(34), boxShadow: MS.soft),
      clipBehavior: Clip.antiAlias,
      child: Stack(alignment: Alignment.topCenter, children: [
        Positioned(
          top: -80,
          left: -60,
          child: Container(width: 260, height: 260, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFFD1E8))),
        ),
        Positioned(
          top: -20,
          right: -80,
          child: Container(width: 230, height: 230, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFCDE7FF))),
        ),
        Positioned(
          bottom: -60,
          left: 90,
          child: Container(width: 150, height: 150, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFEADFFF))),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          child: Column(children: [
            // في الأعلى: نجم سُهيل يمينًا، والتحية في الوسط، ورحّال يسارًا
            Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Sohail(size: wide ? 92 : 70, talking: false),
              const SizedBox(width: 6),
              Expanded(
                child: Column(children: [
                  Text(name.isEmpty ? 'أهلًا بك في مدى' : 'أهلًا يا $name',
                      textAlign: TextAlign.center, maxLines: 2, style: display(wide ? 28 : 22, weight: FontWeight.w800)),
                  Text(
                    (s.streak > 1 ? '${s.streak} أيام متتالية، استمر يا بطل' : 'ابدأ سلسلتك اليوم بمهمة صغيرة') +
                        (s.settings.restDays > 0 && s.streak > 0 ? ' · أيام الراحة المتبقية هذا الأسبوع: ${s.restLeft}' : ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: MC.muted, fontSize: 13),
                  ),
                ]),
              ),
              const SizedBox(width: 6),
              Rahhal(size: wide ? 120 : 92, showStar: false),
            ]),
            const SizedBox(height: 12),
            // فيديو تعريفي قصير يعمل تلقائيًا
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: const IntroVideo(),
            ),
            const SizedBox(height: 10),
            Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
              _pill(code.isEmpty ? '؟' : code, 'مستوى', MC.violet),
              _pill('${s.xp}', 'نقطة', MC.coral),
              _pill('${s.srs.length}', 'كلمة', MC.sky),
            ]),
          ]),
        ),
      ]),
    );
  }
}

/// كبسولات الأقسام الرئيسة الأربعة بألوان سكّرية
class _Capsules extends StatelessWidget {
  final bool wide;
  const _Capsules({required this.wide});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('المحادثة', 'سُهيل متاح الآن', Icons.mic_rounded, const Color(0xFFFFE3F1), const Color(0xFFFF5FA8),
          () => openPage(context, 'المحادثة', const SpeakScreen())),
      ('القواعد', 'دروس وتمارين واختبارات', Icons.account_tree_rounded, const Color(0xFFEADFFF), const Color(0xFF9A6BFF),
          () => openPage(context, 'القواعد', const GrammarScreen())),
      ('المفردات', 'بطاقات ومراجعة ذكية', Icons.style_rounded, const Color(0xFFDDF3FF), const Color(0xFF2E9BEA),
          () => openPage(context, 'مركز المفردات', const VocabScreen())),
      ('القصص', 'أفلام قصيرة وقصص مصوّرة', Icons.movie_filter_rounded, const Color(0xFFFFF0D9), const Color(0xFFF29B2E),
          () => openPage(context, 'القصص', const StoriesScreen())),
    ];
    Widget cap((String, String, IconData, Color, Color, VoidCallback) it) => Material(
          color: it.$4,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: it.$6,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(it.$3, color: it.$5, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(it.$1, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: MC.ink)),
                  ]),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.75), shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded, color: it.$5, size: 20),
                ),
              ]),
            ),
          ),
        );
    if (wide) {
      return Row(children: [
        for (final (i, it) in items.indexed) ...[
          if (i > 0) const SizedBox(width: 12),
          Expanded(child: cap(it)),
        ],
      ]);
    }
    return Column(children: [
      for (final it in items) Padding(padding: const EdgeInsets.only(bottom: 10), child: cap(it)),
    ]);
  }
}


// =====================================================================
// ⏱️ جلسة اليوم: خطة بالدقائق حسب المدة التي اختارها المتعلّم في الإعدادات
// =====================================================================
class _SessionPlan extends StatelessWidget {
  final int minutes;
  const _SessionPlan({required this.minutes});

  @override
  Widget build(BuildContext context) {
    final plan = sessionItems(AppScope.of(context));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFF9FB4FF)])),
            child: const Icon(Icons.timer_rounded, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('جلسة اليوم · $minutes دقيقة', style: display(18, weight: FontWeight.w800)),
              const Tx('مرتّبة حسب أضعف مهاراتك · غيّر المدة من الإعدادات', style: TextStyle(color: MC.muted, fontSize: 12)),
            ]),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(fullscreenDialog: true, builder: (_) => const FocusScreen())),
            icon: const Icon(Icons.center_focus_strong_rounded, size: 18),
            label: const Tx('وضع التركيز'),
          ),
        ]),
        const SizedBox(height: 10),
        for (final it in plan)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: it.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () => it.open(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(children: [
                    Icon(it.icon, color: it.color),
                    const SizedBox(width: 10),
                    Expanded(child: Text(it.title, style: const TextStyle(fontWeight: FontWeight.w700, color: MC.ink))),
                    Pill('${it.minutes} د', bg: Colors.white, fg: it.color),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}


// =====================================================================
// 💡 اقتراح سُهيل للخطوة التالية + تذكير اختبار المستوى + تقرير الأسبوع
// =====================================================================
class _Suggest extends StatelessWidget {
  const _Suggest();
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rec = recommend(s);
    final hasReport = s.cache['wr:${weekKey()}'] != null;
    final isWeekStart = DateTime.now().weekday >= DateTime.friday; // نهاية الأسبوع وقت التقرير
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => rec.$3(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const CircleAvatar(radius: 24, backgroundColor: Color(0xFFF1E8FF), child: Icon(Icons.assistant_rounded, color: MC.teal)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('التالي المقترح: ${rec.$1}', style: const TextStyle(fontWeight: FontWeight.w800, color: MC.ink)),
                  Text(rec.$2, style: const TextStyle(color: MC.muted, fontSize: 12.5)),
                ]),
              ),
              const Icon(Icons.chevron_left_rounded, color: MC.teal),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        ActionChip(
          avatar: const Icon(Icons.insights_rounded, size: 18, color: MC.violet),
          label: Text(isWeekStart && !hasReport ? 'تقرير أسبوعك جاهز للكتابة' : 'مركز التقدّم'),
          onPressed: () => openPage(context, 'مركز التقدّم', const ProgressScreen()),
        ),
        ActionChip(
          avatar: const Icon(Icons.quiz_rounded, size: 18, color: MC.coral),
          label: Text((s.daysSincePlacement ?? 99) > 30 ? 'حان وقت قياس مستواك' : 'مركز الاختبارات'),
          onPressed: () => openPage(context, 'مركز الاختبارات', const TestsScreen()),
        ),
        for (final e in activeEvents())
          ActionChip(
            avatar: Text(e.emoji),
            label: Text('فعالية: ${e.title}'),
            onPressed: () => openPage(context, 'الفعاليات الموسمية', const EventsScreen()),
          ),
        Builder(builder: (_) {
          final p = s.planOn(dayKey());
          final done = p.where((x) => x['done'] == true).length;
          return ActionChip(
            avatar: const Icon(Icons.calendar_month_rounded, size: 18, color: MC.teal),
            label: Text(p.isEmpty ? 'خطّط ليومك' : 'أهداف اليوم $done/${p.length}'),
            onPressed: () => openPage(context, 'تقويم التعلّم', const CalendarScreen()),
          );
        }),
      ]),
    ]);
  }
}


/// 🌟 بطاقة «كلمة اليوم»
class _WordOfDay extends StatelessWidget {
  final AppState s;
  const _WordOfDay({required this.s});

  @override
  Widget build(BuildContext context) {
    final (w, ar, ex) = wordOfDay(s);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFE3F1), Color(0xFFE6DDFF)]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: MS.soft,
      ),
      child: Row(children: [
        const Icon(Icons.auto_awesome_rounded, color: MC.coral, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tx('كلمة اليوم', style: TextStyle(color: MC.muted, fontSize: 12, fontWeight: FontWeight.w700)),
            Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [
              En(w, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(ar, style: display(17, color: MC.coral)),
            ]),
            if (ex.isNotEmpty) En(ex, style: const TextStyle(color: MC.muted, fontSize: 13.5)),
          ]),
        ),
        IconButton(
          tooltip: tr('استمع'),
          onPressed: () => Voice.I.say(w),
          icon: const Icon(Icons.volume_up_rounded, color: MC.violet),
        ),
      ]),
    );
  }
}
