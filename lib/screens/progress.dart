import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../rewards.dart';
import '../ai.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'weekly_report.dart';
import 'motivation_widgets.dart';
import 'grammar.dart';
import 'listen.dart';
import 'review.dart';
import 'speak.dart';
import 'stories.dart';
import 'studio.dart';
import 'tests.dart';
import 'certificates.dart';
import 'events.dart';
import 'vocab.dart';
import 'write.dart';

// =====================================================================
// 📈 مركز التقدّم: خطتي الأسبوعية حسب هدفي، تحديات الأسبوع، خريطة المهارات
// واتجاهها، الهدف الشهري، الشارات والإنجازات، وقت التعلّم، التقرير الأسبوعي،
// واقتراح الخطوة التالية.
// =====================================================================

/// يفتح القسم المناسب لتدريب مهارة
Future<void> openForSkill(BuildContext context, String skill) => switch (skill) {
      'listen' => openPage(context, 'مختبر الاستماع', const ListenScreen()),
      'read' => openPage(context, 'التلخيص', const StudioScreen(start: 'summary')),
      'write' => openPage(context, 'استوديو الكتابة', const WriteScreen()),
      'speak' => openPage(context, 'استوديو المحادثة', const SpeakScreen()),
      'grammar' => openPage(context, 'أكاديمية القواعد', const GrammarScreen()),
      _ => openPage(context, 'مركز المفردات', const VocabScreen()),
    };

/// عناصر الخطة الأسبوعية حسب الهدف ومدة الجلسة: (نوع النشاط، العدد، الوصف)
List<(String, int, String)> weeklyPlan(AppState s) {
  final goal = s.profile?.goal ?? 'work';
  final base = switch (goal) {
    'ielts' => [('speak', 3, 'محادثات'), ('write', 3, 'كتابات مصحّحة'), ('listen', 3, 'تمارين استماع'), ('read', 2, 'قراءات وتلخيصات'), ('words', 20, 'كلمة جديدة')],
    'daily' => [('speak', 4, 'محادثات'), ('listen', 3, 'تمارين استماع'), ('film', 2, 'أفلام قصيرة'), ('words', 15, 'كلمة جديدة'), ('grammar', 1, 'درس قواعد')],
    'travel' => [('speak', 4, 'محادثات'), ('listen', 3, 'تمارين استماع'), ('film', 2, 'أفلام قصيرة'), ('words', 15, 'كلمة جديدة'), ('read', 1, 'قراءة')],
    _ => [('speak', 3, 'محادثات'), ('write', 3, 'كتابات مصحّحة'), ('grammar', 2, 'دروس قواعد'), ('words', 20, 'كلمة جديدة'), ('listen', 2, 'تمارين استماع')],
  };
  final f = (s.settings.sessionMinutes / 10).clamp(0.5, 3.0);
  return [for (final b in base) (b.$1, math.max(1, (b.$2 * f).round()), b.$3)];
}

/// تحديات الأسبوع: ثلاثة تتغيّر كل أسبوع
const _pool = [
  ('c_film', 'film', 2, 'شاهد فيلمين قصيرين وأجب عن أسئلتهما', 40),
  ('c_lesson', 'lesson', 4, 'أنهِ ٤ دروس أو اختبارات قصيرة', 40),
  ('c_speak', 'speak', 5, 'أجرِ ٥ محادثات', 50),
  ('c_review', 'review', 30, 'راجع ٣٠ كلمة في المراجعة الذكية', 40),
  ('c_read', 'read', 2, 'لخّص نصّين', 40),
  ('c_test', 'test', 1, 'أنهِ اختبارًا من مركز الاختبارات', 30),
  ('c_words', 'words', 25, 'احفظ ٢٥ كلمة جديدة', 40),
  ('c_self', 'selfcheck', 2, 'قيّم نفسك بعد محادثتين', 30),
];

List<(String, String, int, String, int)> weeklyChallenges([bool pro = false]) {
  final w = weekKey();
  final seed = w.codeUnits.fold<int>(0, (a, b) => a * 31 + b) & 0x7fffffff;
  final list = _pool.toList()..shuffle(math.Random(seed));
  return [
    ...list.take(3),
    // مكافأة «تحدّي الخبير»: تحدٍّ رابع بمكافأة مضاعفة
    if (pro) ('c_pro', 'test', 3, 'تحدّي الخبير: أنهِ ٣ اختبارات هذا الأسبوع', 120),
  ];
}

String badgeName(String id) {
  final p = id.split(':');
  if (p[0] == 'streak') return 'سلسلة ${p[1]} يومًا';
  const tier = {'bronze': 'البرونزية', 'silver': 'الفضية', 'gold': 'الذهبية'};
  const extra = {'film': 'الأفلام', 'lesson': 'الدروس', 'test': 'الاختبارات'};
  return 'شارة ${AppState.skillAr[p[0]] ?? extra[p[0]] ?? p[0]} ${tier[p.length > 1 ? p[1] : ''] ?? ''}';
}

Color badgeColor(String id) {
  if (id.endsWith('gold')) return MC.gold;
  if (id.endsWith('silver')) return const Color(0xFFA9B4C2);
  if (id.startsWith('streak')) return MC.coral;
  return const Color(0xFFCD8B5A);
}

/// الخطوة التالية المقترحة: (العنوان، السبب، الفعل)
(String, String, Future<void> Function(BuildContext)) recommend(AppState s) {
  final due = s.dueWords().length;
  if (due >= 10) {
    return ('راجع $due كلمة', 'كلمات توشك أن تنساها؛ مراجعتها اليوم تثبّتها طويلًا.',
        (c) => openPage(c, 'المراجعة الذكية', const ReviewScreen()));
  }
  final since = s.daysSincePlacement;
  if (since == null || since > 30) {
    return ('أجرِ الاختبار التشخيصي', since == null ? 'لنعرف نقطة انطلاقك في المهارات الأربع.' : 'مرّ شهر على آخر قياس؛ لنرَ كم تقدّمت.',
        (c) => openPage(c, 'مركز الاختبارات', const TestsScreen(start: 'diagnostic')));
  }
  final w = s.weakestSkill;
  final v = s.skillLevel(w);
  return (
    'درّب ${AppState.skillAr[w]}',
    v == null ? 'لم نقِس هذه المهارة بعد.' : 'أضعف مهاراتك الآن (${v.round()}%)؛ تمرين واحد اليوم يصنع فرقًا.',
    (c) => openForSkill(c, w),
  );
}

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  bool busy = false;
  String err = '';

  String _stats(AppState s) {
    final w = weekKey();
    final act = s.activity[w] ?? {};
    final mins = [for (var i = 0; i < 7; i++) s.minutesOn(DateTime.now().subtract(Duration(days: i)))].fold<int>(0, (a, b) => a + b);
    final levels = [for (final k in AppState.skills) '${k}: ${s.skillLevel(k)?.round() ?? 'not measured'}'].join(', ');
    final top = s.mistakes.reversed.take(8).map((m) => '${m['w']} → ${m['r']}').join(' | ');
    return 'Points this week: ${s.weekXp}. Minutes this week: $mins. Streak: ${s.streak} days. '
        'Activities this week: ${act.entries.map((e) => '${e.key}=${e.value}').join(', ')}. '
        'Skill levels (0-100): $levels. Recent mistakes: $top';
  }

  Future<void> report() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    try {
      final r = await AiService(s.settings).askJson(Prompts.weeklyReport(s.profile ?? Profile(), _stats(s)), quick: true);
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      s.putCache('wr:${weekKey()}', jsonEncode(r));
    } catch (e) {
      setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final rec = recommend(s);
    final plan = weeklyPlan(s);
    final ch = weeklyChallenges(s.isUnlocked('challenge_pro'));
    Map? wr;
    try {
      final raw = s.cache['wr:${weekKey()}'];
      if (raw != null) wr = jsonDecode(raw) as Map;
    } catch (_) {}
    final mg = s.monthGoal;
    final mx = s.monthXp;
    final days = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    final mins = [for (final d in days) s.minutesOn(d)];
    final maxM = math.max(s.settings.sessionMinutes, mins.fold<int>(0, math.max));
    final weekMins = mins.fold<int>(0, (a, b) => a + b);
    const dn = ['اث', 'ث', 'أر', 'خ', 'ج', 'س', 'أح'];

    return PageBody(children: [
      // التقرير الأسبوعي
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GradientButton(
          label: 'تقريرك الأسبوعي وخطة الأسبوع القادم',
          icon: Icons.insights_rounded,
          onPressed: () => openPage(context, 'التقرير الأسبوعي', const WeeklyReportScreen()),
        ),
      ),
      const BadgeShelf(),
      const SizedBox(height: 12),
      // اقتراح الخطوة التالية
      Panel(
        gradient: MG.candy,
        child: Row(children: [
          const Icon(Icons.assistant_rounded, color: MC.plum, size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tx('اقتراح سُهيل', style: TextStyle(color: MC.body, fontSize: 12.5)),
              Text(rec.$1, style: display(19, weight: FontWeight.w800)),
              Text(rec.$2, style: const TextStyle(color: MC.body, fontSize: 13)),
            ]),
          ),
          FilledButton(onPressed: () => rec.$3(context), child: const Tx('ابدأ')),
        ]),
      ),

      // خطتي الأسبوعية حسب الهدف
      const SectionTitle('خطتي هذا الأسبوع'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('مبنية على هدفك (${const {'work': 'العمل', 'ielts': 'الآيلتس', 'daily': 'الحياة اليومية', 'travel': 'السفر'}[s.profile?.goal] ?? 'العمل'}) ومدة جلستك (${s.settings.sessionMinutes} دقيقة)',
              style: const TextStyle(color: MC.muted, fontSize: 12.5)),
          const SizedBox(height: 10),
          for (final p in plan) _goalRow(s.weekCount(p.$1), p.$2, p.$3, () => openForSkill(context, p.$1 == 'words' ? 'vocab' : (p.$1 == 'film' ? 'listen' : p.$1))),
        ]),
      ),

      // الفعاليات الموسمية الجارية
      if (activeEvents().isNotEmpty) ...[
        const SectionTitle('فعالية جارية'),
        for (final e in activeEvents()) EventCard(event: e, state: s),
      ],

      // تحديات الأسبوع
      const SectionTitle('تحديات الأسبوع'),
      for (final c in ch) _challenge(s, c),

      // المكافآت التي تُفتح بالنقاط
      const SectionTitle('مكافآتي'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('معك ${s.xp} نقطة. النقاط لا تُخصم: كل مكافأة تُفتح عندما يبلغ مجموعك حدّها.', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          for (final r in rewards) _reward(s, r),
        ]),
      ),

      // خريطة المهارات
      SectionTitle('خريطة مهاراتي', action: 'قِس الآن', onAction: () => openPage(context, 'مركز الاختبارات', const TestsScreen(start: 'diagnostic'))),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(height: 220, child: CustomPaint(painter: _Radar({for (final k in AppState.skills) k: s.skillLevel(k) ?? 0}))),
          const SizedBox(height: 10),
          for (final k in AppState.skills)
            InkWell(
              onTap: () => openForSkill(context, k),
              child: s.skillLevel(k) == null
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        SizedBox(width: 82, child: Text(AppState.skillAr[k]!, style: const TextStyle(fontWeight: FontWeight.w700))),
                        const Expanded(child: Tx('لم تُقس بعد · اضغط لتتدرّب', style: TextStyle(color: MC.muted, fontSize: 12.5))),
                      ]),
                    )
                  : SkillBar(label: AppState.skillAr[k]!, value: s.skillLevel(k)!, trend: s.skillTrend(k)),
            ),
          const Muted('الدرجة متوسط آخر خمس نتائج في كل مهارة، والسهم يقارن آخر ثلاث بالثلاث التي قبلها. اضغط أي مهارة لتتدرّب عليها.', size: 12),
        ]),
      ),

      // الهدف الشهري
      const SectionTitle('هدف الشهر'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text('$mx', style: display(28, color: MC.coral, weight: FontWeight.w800)),
            Text(' / $mg نقطة', style: const TextStyle(color: MC.muted)),
            const Spacer(),
            Pill(mx >= mg ? 'تحقّق!' : '${((mx / mg) * 100).clamp(0, 100).round()}%', bg: mx >= mg ? MC.mintSoft : MC.coralSoft, fg: mx >= mg ? MC.ok : MC.coral),
          ]),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(value: (mx / mg).clamp(0, 1).toDouble(), minHeight: 12, backgroundColor: MC.line, valueColor: const AlwaysStoppedAnimation(MC.coral)),
          ),
          const SizedBox(height: 6),
          const Muted('يتغيّر الهدف مع مدة الجلسة في الإعدادات.', size: 12),
        ]),
      ),

      // وقت التعلّم
      const SectionTitle('وقت التعلّم'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$weekMins دقيقة في آخر ٧ أيام · المتوسط ${(weekMins / 7).round()} دقيقة يوميًا', style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          SizedBox(
            height: 130,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final (i, m) in mins.indexed)
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Text('$m', style: const TextStyle(fontSize: 11, color: MC.muted)),
                    const SizedBox(height: 4),
                    Container(
                      height: maxM == 0 ? 4.0 : math.max(4.0, 90 * m / maxM),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        gradient: m >= s.settings.sessionMinutes ? const LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFF9FB4FF)], begin: Alignment.bottomCenter, end: Alignment.topCenter) : null,
                        color: m >= s.settings.sessionMinutes ? null : MC.line,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(dn[days[i].weekday - 1], style: const TextStyle(fontSize: 11, color: MC.muted)),
                  ]),
                ),
            ]),
          ),
          const Muted('الأعمدة الملوّنة: أيام بلغت فيها مدة جلستك.', size: 12),
        ]),
      ),

      // التقرير الأسبوعي
      const SectionTitle('تقرير الأسبوع'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (wr == null) ...[
            const Muted('يكتب لك سُهيل تقريرًا عن أسبوعك: نقاط قوتك وضعفك وخطواتك القادمة.', size: 13),
            const SizedBox(height: 10),
            GradientButton(label: 'اكتب تقرير أسبوعي', icon: Icons.summarize_rounded, busy: busy, onPressed: report),
            ErrorText(err),
          ] else ...[
            Text('${wr['headline'] ?? ''}', style: display(17, weight: FontWeight.w800)),
            const SizedBox(height: 8),
            _bullets('نقاط القوة', wr['strengths'], MC.ok, Icons.thumb_up_alt_rounded),
            _bullets('ما يحتاج إلى تدريب', wr['weaknesses'], MC.coral, Icons.flag_rounded),
            _bullets('خطواتك القادمة', wr['next'], MC.violet, Icons.arrow_circle_left_rounded),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(onPressed: busy ? null : report, icon: const Icon(Icons.refresh_rounded), label: const Tx('حدّث التقرير')),
            ),
          ],
        ]),
      ),

      // نقاط الجودة
      if (s.bonusLog.isNotEmpty) ...[
        const SectionTitle('نقاط الجودة والتحسّن'),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: MC.goldDeep),
              const SizedBox(width: 8),
              Expanded(child: Text('${s.bonusTotal} نقطة إضافية كسبتها بجودة أدائك وتحسّنك', style: const TextStyle(fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 6),
            for (final b in s.bonusLog.reversed.take(5))
              Text('+${b['b']} · ${b['why']} في ${AppState.skillAr[b['k']] ?? b['k']} · ${b['d']}', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
            const SizedBox(height: 4),
            const Muted('+٣ للأداء فوق ٧٥٪، و+٥ فوق ٩٠٪، و+٥ إذا تفوّقت على متوسط آخر ثلاث نتائج بعشر درجات.', size: 11.5),
          ]),
        ),
      ],

      // الشارات والإنجازات
      SectionTitle('شاراتي وإنجازاتي', action: 'شارك', onAction: () => openPage(context, 'شارك إنجازك', const ShareCardPage())),
      if (s.achievements.isEmpty)
        const Panel(child: Muted('أول شارة تأتي بعد خمسة أنشطة في أي مهارة. ابدأ الآن!'))
      else
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final a in s.achievements.reversed.take(18))
                Tooltip(
                  message: '${a['d']}',
                  child: InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => openPage(context, 'شارك إنجازك', ShareCardPage(badge: '${a['id']}')),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: badgeColor('${a['id']}').withValues(alpha: 0.16), borderRadius: BorderRadius.circular(99)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.military_tech_rounded, color: badgeColor('${a['id']}'), size: 20),
                      const SizedBox(width: 4),
                      Text(badgeName('${a['id']}'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ]),
                  ),
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            const Muted('برونزية بعد ٥ أنشطة في المهارة، وفضية بعد ٢٠، وذهبية بعد ٥٠.', size: 12),
          ]),
        ),
    ]);
  }

  Widget _reward(AppState s, Reward r) {
    final open = s.isUnlocked(r.id);
    final can = s.xp >= r.xp;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: (open ? MC.mint : (can ? MC.gold : MC.line)).withValues(alpha: 0.25),
          child: Icon(open ? r.icon : (can ? Icons.lock_open_rounded : Icons.lock_rounded), color: open ? MC.ok : (can ? MC.goldDeep : MC.muted)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(r.desc, style: const TextStyle(color: MC.muted, fontSize: 12)),
            if (!open && !can)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(value: (s.xp / r.xp).clamp(0, 1).toDouble(), minHeight: 6, backgroundColor: MC.line, valueColor: const AlwaysStoppedAnimation(MC.gold)),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 8),
        if (open)
          const Pill('مفتوحة', bg: MC.mintSoft, fg: MC.ok, icon: Icons.check_rounded)
        else if (can)
          FilledButton(
            onPressed: () {
              s.unlock(r.id);
              snack(context, '🎁 فُتحت: ${r.title}');
            },
            child: const Tx('افتح'),
          )
        else
          Text('${r.xp}', style: const TextStyle(color: MC.muted, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _goalRow(int got, int need, String label, VoidCallback onTap) {
    final done = got >= need;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: done ? MC.ok : MC.muted, size: 20),
          const SizedBox(width: 8),
          SizedBox(width: 130, child: Text('$need $label', style: const TextStyle(fontWeight: FontWeight.w700))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: (got / need).clamp(0, 1).toDouble(), minHeight: 9, backgroundColor: MC.line, valueColor: AlwaysStoppedAnimation(done ? MC.ok : MC.violet)),
            ),
          ),
          const SizedBox(width: 8),
          Text('$got/$need', style: const TextStyle(color: MC.muted, fontSize: 12.5)),
        ]),
      ),
    );
  }

  Widget _challenge(AppState s, (String, String, int, String, int) c) {
    final got = s.weekCount(c.$2);
    final done = got >= c.$3;
    final claimed = s.isClaimed(c.$1);
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(shape: BoxShape.circle, color: done ? MC.mintSoft : MC.peachSoft),
          child: Icon(done ? Icons.emoji_events_rounded : Icons.flag_circle_rounded, color: done ? MC.ok : MC.peach),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.$4, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: (got / c.$3).clamp(0, 1).toDouble(), minHeight: 7, backgroundColor: MC.line, valueColor: const AlwaysStoppedAnimation(MC.peach)),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        if (claimed)
          const Pill('استُلمت', bg: MC.mintSoft, fg: MC.ok, icon: Icons.check_rounded)
        else if (done)
          FilledButton(onPressed: () => s.claim(c.$1, c.$5), child: Text('+${c.$5}'))
        else
          Text('${math.min(got, c.$3)}/${c.$3}', style: const TextStyle(color: MC.muted)),
      ]),
    );
  }

  Widget _bullets(String title, dynamic list, Color c, IconData icon) {
    final l = ((list as List?) ?? []).map((e) => '$e').where((e) => e.trim().isNotEmpty).toList();
    if (l.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: TextStyle(color: c, fontWeight: FontWeight.w800)),
        for (final x in l)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 16, color: c),
              const SizedBox(width: 6),
              Expanded(child: Text(x, style: const TextStyle(height: 1.5))),
            ]),
          ),
      ]),
    );
  }
}

/// رسم بياني عنكبوتي للمهارات الست
class _Radar extends CustomPainter {
  final Map<String, double> v;
  _Radar(this.v);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 26;
    final keys = AppState.skills;
    final n = keys.length;
    Offset at(int i, double f) {
      final a = -math.pi / 2 + i * 2 * math.pi / n;
      return c + Offset(math.cos(a), math.sin(a)) * r * f;
    }

    final grid = Paint()
      ..color = MC.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final f in [0.25, 0.5, 0.75, 1.0]) {
      final p = Path();
      for (var i = 0; i < n; i++) {
        final o = at(i, f);
        i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      p.close();
      canvas.drawPath(p, grid);
    }
    for (var i = 0; i < n; i++) {
      canvas.drawLine(c, at(i, 1), grid);
    }
    final shape = Path();
    for (var i = 0; i < n; i++) {
      final o = at(i, ((v[keys[i]] ?? 0) / 100).clamp(0.04, 1.0));
      i == 0 ? shape.moveTo(o.dx, o.dy) : shape.lineTo(o.dx, o.dy);
    }
    shape.close();
    canvas.drawPath(
        shape,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0x99FF7AB6), Color(0x998E5CF0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawPath(
        shape,
        Paint()
          ..color = MC.teal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    for (var i = 0; i < n; i++) {
      final tp = TextPainter(
        text: TextSpan(text: AppState.skillAr[keys[i]], style: const TextStyle(color: MC.ink, fontSize: 12, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.rtl,
      )..layout();
      final o = at(i, 1.18);
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _Radar old) => true;
}
