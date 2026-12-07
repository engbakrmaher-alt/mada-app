import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ai.dart';
import '../exporter.dart';
import '../extras.dart';
import '../speech_log.dart';
import '../state.dart';
import '../theme.dart';
import '../usage.dart';
import '../voice.dart';
import '../widgets.dart';
import '../world_data.dart';
import 'theater.dart' show TheaterStore;

// =====================================================================
// 🧠 ذكاء التعلّم: بصمتك التعليمية، والمرشد، والتنبؤ، وخريطة المهارات…
// كل الحسابات على جهازك، وهي تقديرات تساعدك لا وعود.
// =====================================================================

double? _lvl(AppState s, String k) => s.skillLevel(k == 'pron' ? 'speak' : k);

/// دقائق التعلّم في نافذة أيام تنتهي قبل [offset] يومًا
int minutesIn(AppState s, DateTime now, int days, {int offset = 0}) {
  var m = 0;
  for (var i = offset; i < offset + days; i++) {
    m += s.minutesLog[dayKey(now.subtract(Duration(days: i)))] ?? 0;
  }
  return m;
}

/// إنذار مبكر لطيف: (رمز، رسالة)
List<(String, String)> forecastSignals(AppState s, DateTime now) {
  final out = <(String, String)>[];
  final last = minutesIn(s, now, 7), prev = minutesIn(s, now, 7, offset: 7);
  if (prev >= 30 && last < prev * 0.5) out.add(('📉', 'وقت تعلّمك هذا الأسبوع ($last د) أقل من نصف الأسبوع الماضي ($prev د). جلسة قصيرة اليوم تعيدك للمسار.'));
  if (!s.days.contains(dayKey(now)) && s.days.contains(dayKey(now.subtract(const Duration(days: 1))))) {
    out.add(('🔥', 'سلسلتك مهدّدة اليوم: خمس دقائق تكفي لحمايتها.'));
  }
  final log = s.skillLog;
  if (log.length >= 12) {
    double avg(Iterable<Map> l) => l.map((e) => (e['v'] as num).toDouble()).reduce((a, b) => a + b) / l.length;
    final a = avg(log.sublist(log.length - 6)), b = avg(log.sublist(log.length - 12, log.length - 6));
    if (a < b - 12) out.add(('🧩', 'درجاتك الأخيرة أقل من المعتاد؛ ربما الصعوبة ارتفعت فجأة. جرّب مراجعة أسهل ثم عُد.'));
  }
  if (s.dueWords().length >= 25) out.add(('🗂️', 'لديك ${s.dueWords().length} كلمة مستحقة المراجعة؛ المراجعة الآن تمنع النسيان.'));
  return out;
}

/// المرشد: الخطوة التالية مع سببها (قابلة للتفسير)
List<(String, String, String)> mentorSteps(AppState s) {
  final steps = <(String, String, String)>[];
  final levels = {for (final k in AppState.skills) k: s.skillLevel(k)};
  final measured = levels.entries.where((e) => e.value != null).toList()..sort((a, b) => a.value!.compareTo(b.value!));
  if (s.dueWords().isNotEmpty) steps.add(('🗂️', 'راجع ${s.dueWords().length} كلمة', 'لأن موعد مراجعتها حان، والمراجعة في وقتها تثبّتها.'));
  if (measured.isNotEmpty && measured.first.value! < 70) {
    final k = measured.first.key;
    const tool = {
      'listen': 'الاستماع وسط الضوضاء أو محاضرة قصيرة',
      'read': 'مقالة اليوم المبسّطة',
      'write': 'مذكراتي بالإنجليزية',
      'speak': 'ردّ في ٥ ثوانٍ أو مسرح مدى',
      'grammar': 'اكتشف القاعدة بنفسك',
      'vocab': 'عوالم مدى (المهام)',
    };
    steps.add(('🎯', 'درّب ${AppState.skillAr[k]}: ${tool[k]}', 'لأنها أضعف مهاراتك الآن (${measured.first.value!.round()}%).'));
  }
  final missing = levels.entries.where((e) => e.value == null).map((e) => AppState.skillAr[e.key]).toList();
  if (missing.isNotEmpty) steps.add(('🔍', 'قِس مهارة: ${missing.first}', 'لم نقِسها بعد، فلا نستطيع أن نخطّط لها.'));
  if (steps.length < 3) steps.add(('🎭', 'مثّل مشهدًا في مسرح مدى', 'يجمع الاستماع والنطق والحفظ في نشاط ممتع.'));
  return steps.take(3).toList();
}

/// الجاهزية للمستوى التالي: (النسبة، الثقة)
(int, String) readiness(AppState s) {
  final v = [for (final k in AppState.skills) s.skillLevel(k)].whereType<double>().toList();
  if (v.isEmpty) return (0, 'لا توجد بيانات');
  final avg = v.reduce((a, b) => a + b) / v.length;
  final n = s.skillLog.length;
  final conf = n >= 60 && v.length >= 5 ? 'ثقة عالية' : n >= 20 ? 'ثقة متوسطة' : 'ثقة منخفضة';
  return (((avg - 40) / 45 * 100).clamp(0, 100).round(), conf);
}

/// ساعات تعلّم موجّه تقريبية بين كل مستويين (تقدير شائع، يختلف من شخص لآخر)
const levelHours = {'a1': 100, 'a2': 180, 'b1': 200, 'b2': 250, 'c1': 250, 'c2': 0};

/// أسابيع تقديرية للمستوى التالي بخطة يومية
double weeksToNext(String level, int minutesPerDay, int daysPerWeek, double progress) {
  final h = (levelHours[level] ?? 200) * (1 - progress.clamp(0, 0.95));
  final perWeek = minutesPerDay * daysPerWeek / 60;
  return perWeek <= 0 ? double.infinity : h / perWeek;
}

class InsightsHub extends StatelessWidget {
  const InsightsHub({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final signals = forecastSignals(s, DateTime.now());
    final steps = mentorSteps(s);
    final tools = [
      ('🧬', 'بصمتك التعليمية', 'كيف تتعلّم أنت؟ أفضل وقت ومهارة ونشاط.', const LearningDnaScreen()),
      ('🗺️', 'خريطة المهارات', 'ما الذي تحتاجه قبل كل مهارة؟ ومن أين تبدأ الثغرة؟', const SkillMapScreen()),
      ('🚧', 'نقاط التعثّر', 'أين تتكرّر أخطاؤك؟ وما الذي يجب مراجعته؟', const BottlenecksScreen()),
      ('🔮', 'محاكاة خطّتك', 'قارن الخطط: كم أسبوعًا للمستوى التالي؟', const PathSimScreen()),
      ('🎯', 'جلسة تركيز', 'جلسة مقسّمة بمؤقّت واستراحة لتجنّب الإرهاق.', const FocusSessionScreen()),
      ('🔁', 'انقل مهارتك', 'استعمل كلمة تعلّمتها في موقف جديد تمامًا.', const TransferScreen()),
      ('📁', 'ملف إنجازاتك', 'كل إنجازاتك في صفحة واحدة، قابلة للتصدير PDF.', const PortfolioScreen()),
    ];
    return PageBody(children: [
      for (final g in signals)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Panel(color: MC.goldPale, padding: const EdgeInsets.all(12), child: Row(children: [Text(g.$1, style: const TextStyle(fontSize: 24)), const SizedBox(width: 8), Expanded(child: Tx(g.$2))])),
        ),
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFF7C5CFF), Color(0xFFFF5FA8)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('🧑‍🏫 مرشدك يقترح الآن', style: display(18, color: Colors.white)),
          const SizedBox(height: 6),
          for (final st in steps)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(st.$1, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Tx(st.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                    Tx('لماذا؟ ${st.$3}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      Builder(builder: (context) {
        final (pct, conf) = readiness(s);
        return Panel(
          child: Row(children: [
            SizedBox(
              width: 70,
              height: 70,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: pct / 100),
                duration: const Duration(milliseconds: 900),
                builder: (context, v, _) => Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(value: v, strokeWidth: 8, backgroundColor: MC.line, color: MC.teal),
                  Text('${(v * 100).round()}%', style: display(15)),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Tx('جاهزيتك للمستوى التالي', style: display(16)),
                Tx('$conf · تقدير من درجاتك الأخيرة، وليس نتيجة مؤكدة.', style: const TextStyle(color: MC.muted, fontSize: 13)),
              ]),
            ),
          ]),
        );
      }),
      const SizedBox(height: 10),
      for (final t in tools)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: ListTile(
              leading: Text(t.$1, style: const TextStyle(fontSize: 28)),
              title: Tx(t.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Tx(t.$3),
              onTap: () => openPage(context, t.$2, t.$4),
            ),
          ),
        ),
    ]);
  }
}

// ------------------------------------------------------------------ بصمتك التعليمية
class LearningDnaScreen extends StatelessWidget {
  const LearningDnaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final levels = {for (final k in AppState.skills) k: s.skillLevel(k)};
    final counts = <String, int>{};
    for (final w in s.activity.values) {
      for (final e in w.entries) {
        counts[e.key] = (counts[e.key] ?? 0) + e.value;
      }
    }
    final fav = (counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(3).map((e) => e.key).toList();
    final hour = Extras.I.bestHour;
    final mins = minutesIn(s, DateTime.now(), 28);
    final activeDays = [for (var i = 0; i < 28; i++) dayKey(DateTime.now().subtract(Duration(days: i)))].where(s.days.contains).length;
    final listenVsRead = (levels['listen'] ?? 0) - (levels['read'] ?? 0);
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('🧬 بصمتك التعليمية تُحسب على جهازك من نشاطك فقط، وتتغيّر كلما تعلّمت.')),
      const SizedBox(height: 10),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Tx('مهاراتك', style: display(17)),
          const SizedBox(height: 6),
          for (final (i, k) in AppState.skills.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 80, child: Tx(AppState.skillAr[k]!, style: const TextStyle(fontWeight: FontWeight.w700))),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: (levels[k] ?? 0) / 100),
                    duration: Duration(milliseconds: 600 + i * 150),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: v, minHeight: 12, backgroundColor: MC.line, color: HSLColor.fromAHSL(1, 160 + i * 30.0, 0.65, 0.5).toColor()),
                    ),
                  ),
                ),
                SizedBox(width: 48, child: Text(levels[k] == null ? '—' : '${levels[k]!.round()}%', textAlign: TextAlign.end)),
              ]),
            ),
        ]),
      ),
      const SizedBox(height: 10),
      _trait('⏰', 'أفضل وقت لك', hour == null ? 'افتح التطبيق في أوقات مختلفة لنعرف' : 'حوالي الساعة $hour'),
      _trait('📅', 'انتظامك', '$activeDays يومًا من آخر ٢٨ يومًا · $mins دقيقة'),
      _trait('❤️', 'أنشطتك المفضّلة', fav.isEmpty ? 'لا توجد بيانات بعد' : fav.join('، ')),
      _trait(listenVsRead >= 0 ? '👂' : '👀', 'أسلوبك الأقوى', listenVsRead.abs() < 5 ? 'متوازن بين السمع والقراءة' : (listenVsRead > 0 ? 'تتعلّم بالسمع أسرع' : 'تتعلّم بالقراءة أسرع')),
      _trait('🗂️', 'كلماتك', '${s.words.length} كلمة محفوظة'),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () async {
          await UsageCounter.clear();
          if (context.mounted) snack(context, 'مُسح سجل الصفحات الأكثر استخدامًا ✓');
        },
        icon: const Icon(Icons.cleaning_services_rounded),
        label: const Tx('امسح سجل الاستخدام (الواجهة التكيّفية)'),
      ),
    ]);
  }

  Widget _trait(String e, String t, String v) => Card(
        child: ListTile(leading: Text(e, style: const TextStyle(fontSize: 26)), title: Tx(t, style: const TextStyle(fontWeight: FontWeight.w800)), subtitle: Tx(v)),
      );
}

// ------------------------------------------------------------------ خريطة المهارات
class SkillMapScreen extends StatelessWidget {
  const SkillMapScreen({super.key});

  static Map<String, int> depths() {
    final d = <String, int>{};
    int depth(String id) {
      if (d.containsKey(id)) return d[id]!;
      final node = skillGraph.firstWhere((n) => n.$1 == id);
      final v = node.$4.isEmpty ? 0 : node.$4.map(depth).reduce(math.max) + 1;
      return d[id] = v;
    }

    for (final n in skillGraph) {
      depth(n.$1);
    }
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final d = depths();
    final maxD = d.values.reduce(math.max);
    final mistakeTypes = <String, int>{};
    for (final m in s.mistakes) {
      mistakeTypes['${m['t']}'] = (mistakeTypes['${m['t']}'] ?? 0) + 1;
    }
    double? score(String kind) => _lvl(s, kind);
    final weak = [for (final n in skillGraph) if ((score(n.$5) ?? 100) < 60) n];
    // السبب الجذري: أعمق متطلّب سابق ضعيف لكل ثغرة
    final roots = <String>{};
    for (final n in weak) {
      for (final p in n.$4) {
        final pn = skillGraph.firstWhere((x) => x.$1 == p);
        if ((score(pn.$5) ?? 100) < 60) roots.add(pn.$2);
      }
    }
    return PageBody(children: [
      const Panel(color: MC.tealSoft, child: Tx('كل مهارة تعتمد على ما قبلها. الأحمر يحتاج تقوية، والأخضر متمكّن، والرمادي لم يُقَس بعد.')),
      if (roots.isNotEmpty)
        Panel(color: MC.coralSoft, padding: const EdgeInsets.all(12), child: Tx('🔎 السبب الجذري المحتمل لثغراتك: ${roots.join('، ')}. ابدأ بها أولًا.', style: const TextStyle(fontWeight: FontWeight.w800))),
      const SizedBox(height: 10),
      for (var lvl = 0; lvl <= maxD; lvl++) ...[
        Tx(['الأساس', 'الخطوة ٢', 'الخطوة ٣', 'الخطوة ٤', 'الخطوة ٥', 'المتقدّم'][math.min(lvl, 5)], style: display(14, color: MC.muted)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (i, n) in skillGraph.where((n) => d[n.$1] == lvl).indexed)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 300 + (lvl * 3 + i) * 90),
              builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: child)),
              child: Tooltip(
                message: n.$4.isEmpty ? n.$3 : '${n.$3}\n${tr('يحتاج:')} ${n.$4.map((p) => skillGraph.firstWhere((x) => x.$1 == p).$2).join('، ')}',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: score(n.$5) == null ? const Color(0xFFEDEDF2) : (score(n.$5)! >= 75 ? MC.tealSoft : (score(n.$5)! >= 60 ? MC.goldPale : MC.coralSoft)),
                    border: Border.all(color: roots.contains(n.$2) ? MC.coral : Colors.transparent, width: 2),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(n.$2, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(n.$3, style: const TextStyle(fontSize: 11, color: MC.muted)),
                    if (n.$4.isNotEmpty) Text('⬅ ${n.$4.length}', style: const TextStyle(fontSize: 11, color: MC.muted)),
                  ]),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 4),
        if (lvl < maxD) const Center(child: Icon(Icons.keyboard_double_arrow_down_rounded, color: MC.muted)),
      ],
      if (mistakeTypes.isNotEmpty) ...[
        const SizedBox(height: 10),
        Tx('أخطاؤك المسجّلة حسب النوع: ${mistakeTypes.entries.map((e) => '${e.key}: ${e.value}').join(' · ')}', style: const TextStyle(color: MC.muted)),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ نقاط التعثّر
class BottlenecksScreen extends StatelessWidget {
  const BottlenecksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final recent = s.mistakes.length > 80 ? s.mistakes.sublist(s.mistakes.length - 80) : s.mistakes;
    final byType = <String, int>{};
    final repeated = <String, int>{};
    for (final m in recent) {
      byType['${m['t']}'] = (byType['${m['t']}'] ?? 0) + 1;
      final key = '${m['w']} → ${m['r']}';
      repeated[key] = (repeated[key] ?? 0) + 1;
    }
    final reps = (repeated.entries.where((e) => e.value >= 2).toList()..sort((a, b) => b.value.compareTo(a.value))).take(8).toList();
    final weakTypes = <String, (double, int)>{};
    for (final h in s.history) {
      final t = '${h['type']}';
      final v = (h['score'] as num?)?.toDouble();
      if (v == null) continue;
      final cur = weakTypes[t] ?? (0, 0);
      weakTypes[t] = (cur.$1 + v, cur.$2 + 1);
    }
    final lows = weakTypes.entries.where((e) => e.value.$2 >= 2 && e.value.$1 / e.value.$2 < 60).toList();
    const typeAr = {'grammar': 'القواعد', 'speak': 'المحادثة', 'write': 'الكتابة', 'vocab': 'المفردات', 'listen': 'الاستماع', 'pron': 'النطق'};
    return PageBody(children: [
      if (recent.isEmpty && lows.isEmpty) const Panel(child: Tx('لا توجد أخطاء مسجّلة كافية بعد. استمر في التدريب، وسنكشف لك نقاط التعثّر.')),
      if (byType.isNotEmpty)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Tx('أين تتعثّر أكثر؟', style: display(17)),
            const SizedBox(height: 6),
            for (final e in (byType.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(width: 80, child: Tx(typeAr[e.key] ?? e.key)),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: e.value / recent.length, minHeight: 10, backgroundColor: MC.line, color: MC.coral),
                    ),
                  ),
                  SizedBox(width: 36, child: Text('${e.value}', textAlign: TextAlign.end)),
                ]),
              ),
          ]),
        ),
      if (reps.isNotEmpty) ...[
        const SizedBox(height: 10),
        Tx('🔁 أخطاء تتكرّر (راجعها اليوم)', style: display(16)),
        for (final e in reps)
          Card(child: ListTile(title: En(e.key, style: const TextStyle(fontWeight: FontWeight.w700)), trailing: Text('×${e.value}', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w900)))),
      ],
      if (lows.isNotEmpty) ...[
        const SizedBox(height: 10),
        Tx('📉 أنشطة متوسط درجاتك فيها أقل من ٦٠٪', style: display(16)),
        for (final e in lows) Card(child: ListTile(title: Text(e.key), trailing: Text('${(e.value.$1 / e.value.$2).round()}%'))),
      ],
    ]);
  }
}

// ------------------------------------------------------------------ محاكاة الخطة
class PathSimScreen extends StatefulWidget {
  const PathSimScreen({super.key});
  @override
  State<PathSimScreen> createState() => _PathSimScreenState();
}

class _PathSimScreenState extends State<PathSimScreen> {
  int days = 5;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final level = s.profile?.level ?? 'b1';
    final (pct, _) = readiness(s);
    const plans = [10, 20, 30, 45, 60];
    final weeks = [for (final m in plans) weeksToNext(level, m, days, pct / 100)];
    final maxW = weeks.where((w) => w.isFinite).fold<double>(1, math.max);
    return PageBody(children: [
      Panel(
        color: MC.tealSoft,
        child: Tx('مستواك ${level.toUpperCase()} · تقدّمك نحو التالي نحو $pct٪. الأرقام تقديرية مبنية على متوسط ساعات التعلّم الموجّه، وتختلف من شخص لآخر.'),
      ),
      const SizedBox(height: 10),
      Row(children: [
        const Tx('أيام في الأسبوع:'),
        Expanded(child: Slider(value: days.toDouble(), min: 1, max: 7, divisions: 6, label: '$days', onChanged: (v) => setState(() => days = v.round()))),
        Text('$days', style: display(16)),
      ]),
      const SizedBox(height: 6),
      for (final (i, m) in plans.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            SizedBox(width: 90, child: Tx('$m دقيقة/يوم', style: const TextStyle(fontWeight: FontWeight.w700))),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: weeks[i].isFinite ? weeks[i] / maxW : 1),
                duration: const Duration(milliseconds: 600),
                builder: (context, v, _) => Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: v.clamp(0.05, 1.0),
                    child: Container(height: 22, decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), gradient: LinearGradient(colors: [MC.teal, HSLColor.fromAHSL(1, 160 - i * 25.0, 0.7, 0.5).toColor()]))),
                  ),
                ),
              ),
            ),
            SizedBox(width: 90, child: Tx(weeks[i].isFinite ? '${weeks[i].ceil()} أسبوعًا' : '—', textAlign: TextAlign.end)),
          ]),
        ),
      const SizedBox(height: 8),
      const Muted('💡 الانتظام أهم من الطول: ٢٠ دقيقة كل يوم أفضل من ساعتين مرة في الأسبوع.'),
    ]);
  }
}

// ------------------------------------------------------------------ جلسة التركيز
class FocusSessionScreen extends StatefulWidget {
  const FocusSessionScreen({super.key});
  @override
  State<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends State<FocusSessionScreen> {
  int total = 15, left = 0, phase = 0;
  Timer? timer;
  bool running = false;

  List<(String, String, int)> get phases => [
        ('🔥', 'إحماء: راجع كلماتك المستحقة', (total * 0.2).round()),
        ('🎯', 'التركيز: أضعف مهارة لديك (انظر «مرشدك»)', (total * 0.6).round()),
        ('✅', 'تثبيت: اكتب ٣ جمل بما تعلّمته', total - (total * 0.2).round() - (total * 0.6).round()),
      ];

  void _start() {
    setState(() {
      running = true;
      phase = 0;
      left = phases[0].$3 * 60;
    });
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) {
        if (phase < 2) {
          phase++;
          left = phases[phase].$3 * 60;
          Voice.I.say('Next step.');
        } else {
          timer?.cancel();
          running = false;
          AppScope.read(context).addXp(5);
          Voice.I.say('Great job! Time for a short break.');
          snack(context, 'أحسنت! خذ استراحة ٥ دقائق قبل جلسة أخرى ☕');
        }
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageBody(children: [
        const Panel(color: MC.tealSoft, child: Tx('جلسة قصيرة مقسّمة إلى ثلاث مراحل حتى لا يتشتّت انتباهك أو تُرهق، ثم استراحة. أغلق الإشعارات الأخرى أثناءها.')),
        const SizedBox(height: 10),
        if (!running) ...[
          Wrap(spacing: 8, children: [for (final m in const [10, 15, 25]) ChoiceChip(label: Tx('$m دقيقة'), selected: total == m, onSelected: (_) => setState(() => total = m))]),
          const SizedBox(height: 10),
        ],
        for (final (i, p) in phases.indexed)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: running && i == phase ? MC.goldPale : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: running && i == phase ? MC.goldDeep : MC.line, width: running && i == phase ? 2 : 1),
            ),
            child: Row(children: [
              Text(p.$1, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              Expanded(child: Tx(p.$2, style: const TextStyle(fontWeight: FontWeight.w700))),
              Tx('${p.$3} د'),
            ]),
          ),
        if (running)
          Center(child: Text('${(left ~/ 60).toString().padLeft(2, '0')}:${(left % 60).toString().padLeft(2, '0')}', style: display(52, color: MC.violet))),
        const SizedBox(height: 8),
        GradientButton(
          label: running ? 'أنهِ الجلسة' : 'ابدأ',
          icon: running ? Icons.stop_rounded : Icons.timer_rounded,
          onPressed: running
              ? () {
                  timer?.cancel();
                  setState(() => running = false);
                }
              : _start,
        ),
      ]);
}

// ------------------------------------------------------------------ انقل مهارتك
class TransferScreen extends StatefulWidget {
  const TransferScreen({super.key});
  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  String word = '', context0 = '';
  final ctrl = TextEditingController();
  bool busy = false;
  String err = '';
  Map? res;

  Future<void> _new() async {
    final s = AppScope.read(context);
    final pool = s.words.isEmpty ? ['take care of', 'although', 'look forward to', 'achieve', 'convince'] : s.words.map((w) => w.word).toList();
    word = pool[math.Random().nextInt(pool.length)];
    setState(() {
      busy = true;
      res = null;
      err = '';
      ctrl.clear();
    });
    try {
      final c = await AiService(s.settings).ask('Give ONE unusual everyday context (one short English sentence, e.g. "You are writing a note to your new neighbour") where a learner could naturally use "$word". Reply with the sentence only.', quick: true);
      context0 = c.trim();
    } catch (e) {
      err = errText(e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _check() async {
    final s = AppScope.read(context);
    setState(() => busy = true);
    try {
      final r = await AiService(s.settings).askJson('''Skill transfer task. Target item: "$word". New context: $context0
Learner sentence: "${ctrl.text.trim()}"
Rubric: uses the item correctly (40), fits the new context (30), grammar (30). Return ONLY JSON: {"score":0-100,"feedback_ar":"two sentences in Modern Standard Arabic","better":"an improved sentence"}''');
      if (r is Map) {
        res = r;
        s.addXp(3);
        s.logSkill('write', (r['score'] as num?)?.round() ?? 50, 'transfer');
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
        const Panel(color: MC.tealSoft, child: Tx('تعرف الكلمة؟ الإتقان الحقيقي أن تستعملها في موقف جديد لم تره من قبل. سنعطيك كلمة من كلماتك وموقفًا غريبًا.')),
        const SizedBox(height: 8),
        GradientButton(label: busy && word.isEmpty ? 'لحظة…' : (word.isEmpty ? 'ابدأ' : 'كلمة أخرى'), icon: Icons.swap_horiz_rounded, onPressed: busy ? null : _new),
        ErrorText(err),
        if (word.isNotEmpty && context0.isNotEmpty) ...[
          const SizedBox(height: 8),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              En('🎯 $word', style: display(20)),
              En(context0, style: const TextStyle(fontSize: 16)),
            ]),
          ),
          TextField(controller: ctrl, maxLines: 3, textDirection: TextDirection.ltr, decoration: InputDecoration(labelText: tr('اكتب جملتك'), border: const OutlineInputBorder())),
          const SizedBox(height: 8),
          FilledButton(onPressed: busy ? null : _check, child: const Tx('قيّمني')),
          if (res != null)
            Panel(
              color: MC.tealSoft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Tx('${res!['score']}%', style: display(20)),
                Text('${res!['feedback_ar'] ?? ''}'),
                En('⭐ ${res!['better'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
        ],
      ]);
}

// ------------------------------------------------------------------ ملف الإنجازات
class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});
  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  final key = GlobalKey();
  int journal = 0, plays = 0;
  List<SpeechEntry> speech = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    try {
      journal = (jsonDecode(p.getString('mada_journal') ?? '[]') as List).length;
    } catch (_) {}
    final st = await TheaterStore.stats();
    plays = (st['n'] as num?)?.toInt() ?? 0;
    speech = await SpeechLog.all();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final c = compareSpeech(speech);
    final best = s.tests.isEmpty ? null : s.tests.map((t) => (t['v'] as num?)?.toInt() ?? 0).reduce(math.max);
    final items = [
      ('⭐', 'النقاط', '${s.xp}'),
      ('🔥', 'أطول سلسلة الآن', '${s.streak} يوم'),
      ('🗂️', 'الكلمات المحفوظة', '${s.words.length}'),
      ('📝', 'الاختبارات', '${s.tests.length}${best != null ? ' · أعلى درجة $best%' : ''}'),
      ('📔', 'صفحات المذكرات', '$journal'),
      ('🎭', 'عروض المسرح', '$plays'),
      if (c != null) ('🗣️', 'سرعة الكلام', '${c.wpmFrom.round()} ← ${c.wpmTo.round()} كلمة/دقيقة'),
    ];
    return PageBody(children: [
      RepaintBoundary(
        key: key,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('مدى · Mada', style: display(14, color: MC.muted)),
            Tx('ملف إنجازات ${s.profile?.name ?? ''}', style: display(22)),
            Tx('المستوى ${(s.profile?.level ?? '').toUpperCase()} · ${dayKey()}', style: const TextStyle(color: MC.muted)),
            const Divider(height: 24),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Text(it.$1, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Tx(it.$2, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(it.$3, style: const TextStyle(fontWeight: FontWeight.w900)),
                ]),
              ),
            const Divider(height: 24),
            for (final k in AppState.skills)
              if (s.skillLevel(k) != null) Tx('${AppState.skillAr[k]}: ${s.skillLevel(k)!.round()}%'),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      GradientButton(label: 'صدّر PDF', icon: Icons.picture_as_pdf_rounded, onPressed: () => exportPdf(context, [key], 'mada-portfolio')),
    ]);
  }
}
