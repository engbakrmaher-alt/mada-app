import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../weekly_report.dart';
import '../widgets.dart';
import 'teacher_tools.dart' show shareReport;

/// 📊 شاشة التقرير الأسبوعي
class WeeklyReportScreen extends StatelessWidget {
  const WeeklyReportScreen({super.key});

  Widget _stat(String label, String value, int? change, IconData icon, Color c) => Container(
        width: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: c),
          const SizedBox(height: 6),
          Text(value, style: display(26, color: MC.ink)),
          Tx(label, style: const TextStyle(color: MC.muted)),
          if (change != null)
            Text('${change >= 0 ? '▲' : '▼'} ${change.abs()}٪',
                style: TextStyle(color: change >= 0 ? MC.teal : MC.bad, fontWeight: FontWeight.w800)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final r = buildWeeklyReport(s);
    final now = DateTime.now();
    return PageBody(children: [
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFFFFD6E8), Color(0xFFE6DDFF)]),
        child: Row(children: [
          const Sohail(size: 70, talking: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('تقريرك الأسبوعي', style: display(22)),
              Tx(
                r.activeDays >= 5
                    ? 'أسبوع رائع: تعلّمت ${r.activeDays} أيام من ٧!'
                    : r.activeDays >= 2
                        ? 'تعلّمت ${r.activeDays} أيام هذا الأسبوع. لنجعلها ٥ في الأسبوع القادم.'
                        : 'أسبوع هادئ. خطة قصيرة بالأسفل تعيدك إلى الطريق.',
                style: const TextStyle(color: MC.ink, height: 1.5),
              ),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      Wrap(spacing: 10, runSpacing: 10, children: [
        _stat('دقيقة تعلّم', '${r.minutes}', WeeklyReport.change(r.minutes, r.minutesPrev), Icons.timer_rounded, MC.coral),
        _stat('نقطة', '${r.xp}', WeeklyReport.change(r.xp, r.xpPrev), Icons.star_rounded, MC.violet),
        _stat('كلمة جديدة', '${r.newWords}', null, Icons.style_rounded, MC.sky),
        _stat('مراجعة', '${r.reviews}', null, Icons.replay_rounded, MC.teal),
      ]),
      const SizedBox(height: 20),
      const SectionTitle('مهاراتك هذا الأسبوع'),
      Panel(
        child: Column(children: [
          for (final k in AppState.skills)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(width: 90, child: Tx(AppState.skillAr[k]!, style: TextStyle(fontWeight: k == r.weakestSkill ? FontWeight.w900 : FontWeight.w600))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: (r.skills[k] ?? 0) / 100,
                      minHeight: 10,
                      backgroundColor: MC.line,
                      color: k == r.weakestSkill ? MC.coral : MC.teal,
                    ),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: Text(
                    r.skills[k] == null ? '—' : '${r.skills[k]!.round()}${r.skillsPrev[k] != null ? (r.skills[k]! >= r.skillsPrev[k]! ? ' ▲' : ' ▼') : ''}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ]),
            ),
          const SizedBox(height: 6),
          Tx('تحتاج تركيزًا: ${AppState.skillAr[r.weakestSkill]}', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w800)),
        ]),
      ),
      const SizedBox(height: 20),
      const SectionTitle('نقاط الضعف'),
      Panel(
        child: r.weakPoints.isEmpty
            ? const Tx('لا أخطاء مسجّلة هذا الأسبوع. أحسنت!', style: TextStyle(color: MC.muted))
            : Column(children: [
                for (final (label, n) in r.weakPoints)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: MC.coralSoft, child: Text('$n', style: const TextStyle(color: MC.coral, fontWeight: FontWeight.w800))),
                    title: Text(label),
                  ),
              ]),
      ),
      const SizedBox(height: 20),
      const SectionTitle('خطة الأسبوع القادم'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (d, task) in r.plan)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFFF9BC9), Color(0xFF9FB4FF)])),
                  child: Text('$d', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Padding(padding: const EdgeInsets.only(top: 6), child: Tx(task))),
              ]),
            ),
          const SizedBox(height: 12),
          GradientButton(
            label: 'أضف الخطة إلى تقويمي',
            icon: Icons.event_available_rounded,
            onPressed: () {
              for (final (d, task) in r.plan) {
                s.addPlan(dayKey(DateTime(now.year, now.month, now.day + d)), task);
              }
              snack(context, 'أُضيفت ${r.plan.length} مهام إلى «التقويم».');
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
            onPressed: () => shareReport(
              context,
              '📊 ${tr('تقريري الأسبوعي في «مدى»')}\n'
              '${tr('دقائق التعلّم')}: ${r.minutes} · ${tr('النقاط')}: ${r.xp} · ${tr('أيام النشاط')}: ${r.activeDays}/7\n'
              '${tr('كلمات جديدة')}: ${r.newWords} · ${tr('مراجعات')}: ${r.reviews}\n'
              '${tr('أحتاج تركيزًا على')}: ${AppState.skillAr[r.weakestSkill]}',
              whatsapp: true,
            ),
            icon: const Icon(Icons.send_rounded),
            label: const Tx('أرسل التقرير لوليّ أمري (واتساب)'),
          ),
        ]),
      ),
    ]);
  }
}
