import 'dart:convert';

import 'package:flutter/material.dart';

import '../ai.dart';
import '../characters.dart';
import '../placement_data.dart';
import '../prompts.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'grammar.dart';
import 'listen.dart';
import 'pronounce.dart';
import 'review.dart';
import 'speak.dart';
import 'stories.dart';
import 'vocab.dart';
import 'write.dart';

// =====================================================================
// 📊 التقارير: رسم النقاط، سجل الأخطاء، والمحلّل الذكي لنقاط الضعف
// مع خطة تعلّم شخصية لسبعة أيام.
// =====================================================================

const mistakeTypesAr = {
  'grammar': 'القواعد',
  'speak': 'المحادثة',
  'write': 'الكتابة',
  'vocab': 'المفردات',
  'listen': 'الاستماع',
  'pron': 'النطق',
};

const mistakeColors = {
  'grammar': MC.teal,
  'speak': MC.mint,
  'write': MC.goldDeep,
  'vocab': MC.coral,
  'listen': MC.deep,
  'pron': MC.violet,
};

/// رسم أعمدة تفاعلي لنقاط آخر 7 أو 30 يومًا
class XpChart extends StatefulWidget {
  const XpChart({super.key});
  @override
  State<XpChart> createState() => _XpChartState();
}

class _XpChartState extends State<XpChart> {
  int days = 7;
  int? sel;

  static const _wd = {1: 'ن', 2: 'ث', 3: 'ر', 4: 'خ', 5: 'ج', 6: 'س', 7: 'ح'};

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final data = s.lastDays(days);
    final maxV = data.fold<int>(10, (m, e) => e.$2 > m ? e.$2 : m);
    final total = data.fold<int>(0, (m, e) => m + e.$2);
    final active = data.where((e) => e.$2 > 0).length;
    final shown = sel != null && sel! < data.length ? data[sel!] : null;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: MS.soft),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(shown == null ? '$total نقطة' : '${shown.$2} نقطة', style: display(22, color: MC.deep)),
              Text(shown == null ? 'نشطت $active من $days يومًا' : dayKey(shown.$1),
                  style: const TextStyle(color: MC.muted, fontSize: 12.5)),
            ]),
          ),
          Choice<int>(
            options: const [(7, 'أسبوع'), (30, 'شهر')],
            value: days,
            onChanged: (v) => setState(() {
              days = v;
              sel = null;
            }),
          ),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 150,
          child: LayoutBuilder(builder: (context, c) {
            final n = data.length;
            final gap = n > 10 ? 3.0 : 10.0;
            final w = (c.maxWidth - gap * (n - 1)) / n;
            return Directionality(
              textDirection: TextDirection.ltr, // الزمن من اليسار إلى اليمين
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final (i, e) in data.indexed) ...[
                  if (i > 0) SizedBox(width: gap),
                  GestureDetector(
                    onTap: () => setState(() => sel = sel == i ? null : i),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                        width: w,
                        height: 6 + 112 * (e.$2 / maxV),
                        decoration: BoxDecoration(
                          gradient: sel == i
                              ? MG.gold
                              : (i == n - 1 ? MG.ocean : const LinearGradient(colors: [MC.sea, MC.teal], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
                          borderRadius: BorderRadius.circular(n > 10 ? 4 : 10),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 16,
                        child: n <= 10
                            ? Text(_wd[e.$1.weekday]!, style: const TextStyle(fontSize: 11, color: MC.muted))
                            : null,
                      ),
                    ]),
                  ),
                ],
              ]),
            );
          }),
        ),
      ]),
    );
  }
}

/// بطاقة توزيع الأخطاء حسب المهارة
class MistakeBreakdown extends StatelessWidget {
  const MistakeBreakdown({super.key});
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final counts = s.mistakeCounts;
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => openPage(context, 'سجل الأخطاء', const MistakesScreen()),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.history_edu_rounded, color: MC.coral),
              const SizedBox(width: 8),
              Expanded(child: Tx('سجل الأخطاء', style: display(16))),
              Text('$total', style: display(18, color: MC.coral)),
              const Icon(Icons.chevron_left_rounded, color: MC.muted),
            ]),
            const SizedBox(height: 12),
            if (total == 0)
              const Muted('ستظهر هنا أخطاؤك من المحادثة والكتابة والقواعد والمراجعة، لتتعلّم منها.', size: 13)
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Row(children: [
                  for (final e in counts.entries)
                    Expanded(flex: e.value, child: Container(height: 12, color: mistakeColors[e.key] ?? MC.muted)),
                ]),
              ),
              const SizedBox(height: 10),
              Wrap(spacing: 12, runSpacing: 6, children: [
                for (final e in counts.entries)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: mistakeColors[e.key] ?? MC.muted, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                    Text('${mistakeTypesAr[e.key] ?? e.key} ${e.value}', style: const TextStyle(fontSize: 12.5, color: MC.body)),
                  ]),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- سجل الأخطاء
class MistakesScreen extends StatefulWidget {
  const MistakesScreen({super.key});
  @override
  State<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends State<MistakesScreen> {
  String filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.mistakes.reversed.where((m) => filter == 'all' || m['t'] == filter).toList();
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
      Choice<String>(
        options: [('all', 'الكل'), for (final e in mistakeTypesAr.entries) (e.key, e.value)],
        value: filter,
        onChanged: (v) => setState(() => filter = v),
      ),
      const SizedBox(height: 16),
      if (list.isEmpty) const Muted('لا أخطاء مسجّلة هنا بعد.'),
      for (final m in list.take(150))
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: MC.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Pill(mistakeTypesAr[m['t']] ?? '${m['t']}',
                  bg: (mistakeColors[m['t']] ?? MC.muted).withValues(alpha: 0.12), fg: mistakeColors[m['t']] ?? MC.muted),
              const Spacer(),
              Text('${m['d'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 11.5)),
            ]),
            const SizedBox(height: 8),
            if ('${m['w']}'.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text('${m['w']}', style: const TextStyle(color: MC.bad, decoration: TextDecoration.lineThrough)),
              ),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text('${m['r']}', style: const TextStyle(color: MC.ok, fontWeight: FontWeight.w700)),
            ),
            if ('${m['n'] ?? ''}'.isNotEmpty) Muted('${m['n']}', size: 13),
          ]),
        ),
    ]);
  }
}

// ---------------------------------------------------------------- المحلّل الذكي والخطة الشخصية
class AnalystScreen extends StatefulWidget {
  const AnalystScreen({super.key});
  @override
  State<AnalystScreen> createState() => _AnalystScreenState();
}

class _AnalystScreenState extends State<AnalystScreen> {
  Map? data;
  bool busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = AppScope.read(context).cache['plan'];
      if (c != null) {
        try {
          setState(() => data = jsonDecode(c) as Map);
        } catch (_) {}
      }
    });
  }

  Future<void> _analyze() async {
    final s = AppScope.read(context);
    setState(() {
      busy = true;
      err = '';
    });
    final p = s.profile ?? Profile();
    final types = <String, int>{};
    for (final h in s.history) {
      types['${h['type']}'] = (types['${h['type']}'] ?? 0) + 1;
    }
    final stats = 'level ${levelAr[p.level] ?? p.level}; total points ${s.xp}; streak ${s.streak} days; '
        'saved words ${s.words.length}; hard words ${s.hardWords.length}; grammar lessons done ${s.doneLessons.length}; '
        'activities: $types; mistakes by skill: ${s.mistakeCounts}';
    final sample = [
      for (final m in s.mistakes.reversed.take(25)) '${m['t']}: ${m['w']} -> ${m['r']}',
    ];
    try {
      final r = await AiService(s.settings).askJson(Prompts.analyst(p, stats, sample));
      if (r is! Map) throw AiError('وصل الرد بشكل غير متوقع.');
      s.putCache('plan', jsonEncode(r));
      if (mounted) setState(() => data = r);
    } catch (e) {
      if (mounted) setState(() => err = errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _go(String section) {
    final c = context;
    switch (section) {
      case 'grammar':
        openPage(c, 'القواعد', const GrammarScreen());
      case 'vocab':
        openPage(c, 'المفردات', const VocabScreen());
      case 'speak':
        openPage(c, 'استوديو المحادثة', const SpeakScreen());
      case 'write':
        openPage(c, 'الكتابة', const WriteScreen());
      case 'listen':
        openPage(c, 'الاستماع', const ListenScreen());
      case 'pron':
        openPage(c, 'النطق', const PronounceScreen());
      case 'stories':
        openPage(c, 'مكتبة القراءة', const StoriesScreen());
      default:
        openPage(c, 'المراجعة الذكية', const ReviewScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 12, 18, 40), children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(26), boxShadow: MS.glow(MC.deep)),
        child: Row(children: [
          const Sohail(size: 70, talking: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('المحلّل الذكي', style: display(20, color: Colors.white)),
              const SizedBox(height: 4),
              const Tx('يقرأ نشاطك وأخطاءك، ويكتشف نقاط ضعفك، ويبني لك خطة لسبعة أيام.',
                  style: TextStyle(color: MC.tealText, height: 1.6, fontSize: 13.5)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      GradientButton(
        label: d == null ? 'حلّل مستواي وابنِ خطتي' : 'حدّث التحليل والخطة',
        icon: Icons.insights_rounded,
        busy: busy,
        gradient: MG.gold,
        textColor: MC.night,
        onPressed: _analyze,
      ),
      if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: ErrorText(err)),
      if (d != null) ...[
        const SizedBox(height: 18),
        Panel(child: Text('${d['summary_ar'] ?? ''}', style: const TextStyle(height: 1.75, fontSize: 15))),
        const SectionTitle('نقاط تحتاج تقوية'),
        for (final w in ((d['weak'] as List?) ?? []).whereType<Map>())
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: const BorderDirectional(start: BorderSide(color: MC.coral, width: 4)),
              boxShadow: MS.soft,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${w['skill_ar'] ?? ''}', style: display(15)),
              const SizedBox(height: 4),
              Text('${w['why_ar'] ?? ''}', style: const TextStyle(color: MC.body, height: 1.6)),
              const SizedBox(height: 6),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.lightbulb_rounded, size: 18, color: MC.goldDeep),
                const SizedBox(width: 6),
                Expanded(child: Text('${w['tip_ar'] ?? ''}', style: const TextStyle(color: MC.goldText, height: 1.6))),
              ]),
            ]),
          ),
        const SizedBox(height: 8),
        const SectionTitle('خطتك الشخصية لسبعة أيام'),
        for (final (i, t) in ((d['plan'] as List?) ?? []).whereType<Map>().indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _go('${t['section']}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(gradient: MG.ocean, borderRadius: BorderRadius.circular(12)),
                      child: Text('${i + 1}', style: display(16, color: Colors.white)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${t['day_ar'] ?? ''}', style: const TextStyle(color: MC.muted, fontSize: 12)),
                        Text('${t['task_ar'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5)),
                      ]),
                    ),
                    const Icon(Icons.play_circle_fill_rounded, color: MC.teal, size: 28),
                  ]),
                ),
              ),
            ),
          ),
      ],
    ]);
  }
}
