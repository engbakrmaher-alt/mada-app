import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'progress.dart';
import 'review.dart';

// =====================================================================
// 📅 تقويم التعلّم الأسبوعي (10.2):
// أهدافك لكل يوم، ومواعيد مراجعة الكلمات، ودقائق التعلّم والنقاط.
// =====================================================================

const _dayAr = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int offset = 0; // أسابيع قبل/بعد الحالي
  late DateTime sel = _today();

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  List<DateTime> get week {
    final t = _today();
    final monday = DateTime(t.year, t.month, t.day - (t.weekday - 1) + offset * 7);
    return [for (var i = 0; i < 7; i++) DateTime(monday.year, monday.month, monday.day + i)];
  }

  Future<void> add(String day) async {
    final c = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Tx('هدف جديد لهذا اليوم'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'مثل: درس قواعد عن المضارع التام'),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final q in const ['مراجعة الكلمات', 'محادثة ١٠ دقائق', 'فيلم قصير', 'درس قواعد', 'قراءة نص', 'كتابة فقرة'])
              ActionChip(label: Text(q), onPressed: () => Navigator.pop(ctx, q)),
          ]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Tx('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Tx('أضف')),
        ],
      ),
    );
    c.dispose();
    if (text != null && text.trim().isNotEmpty && mounted) AppScope.read(context).addPlan(day, text);
  }

  /// يوزّع الخطة الأسبوعية المقترحة على أيام الأسبوع الباقية
  void fillFromPlan() {
    final s = AppScope.read(context);
    final t = _today();
    final days = week.where((d) => !d.isBefore(t)).toList();
    if (days.isEmpty) return;
    var k = 0;
    for (final p in weeklyPlan(s)) {
      final left = p.$2 - s.weekCount(p.$1);
      if (left <= 0) continue;
      final per = (left / days.length).ceil();
      for (var i = 0; i < days.length && k < 60; i++) {
        final n = (left - i * per).clamp(0, per);
        if (n > 0) {
          s.addPlan(dayKey(days[i]), '$n ${p.$3}');
          k++;
        }
      }
    }
    snack(context, 'وُزّعت خطة الأسبوع على الأيام الباقية');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final days = week;
    final selKey = dayKey(sel);
    final items = s.planOn(selKey);
    final due = s.dueOn(selKey);
    final isPast = sel.isBefore(_today());
    final mins = s.minutesLog[selKey] ?? 0;
    final xp = s.xpLog[selKey] ?? 0;
    final tests = s.tests.where((t) => t['d'] == selKey).toList();

    return PageBody(children: [
      Row(children: [
        IconButton(tooltip: 'الأسبوع السابق', onPressed: () => setState(() => offset--), icon: const Icon(Icons.chevron_right_rounded)),
        Expanded(
          child: Text(
            offset == 0 ? 'هذا الأسبوع' : (offset == 1 ? 'الأسبوع القادم' : (offset == -1 ? 'الأسبوع الماضي' : '${dayKey(days.first)} ← ${dayKey(days.last)}')),
            textAlign: TextAlign.center,
            style: display(18, weight: FontWeight.w800),
          ),
        ),
        IconButton(tooltip: 'الأسبوع التالي', onPressed: () => setState(() => offset++), icon: const Icon(Icons.chevron_left_rounded)),
      ]),
      const SizedBox(height: 6),
      Row(children: [
        for (final (i, d) in days.indexed)
          Expanded(
            child: Builder(builder: (_) {
              final k = dayKey(d);
              final p = s.planOn(k);
              final done = p.isNotEmpty && p.every((x) => x['done'] == true);
              final stamped = s.days.contains(k);
              final isSel = k == selKey;
              final today = k == dayKey();
              return Semantics(
                button: true,
                selected: isSel,
                label: '${_dayAr[i]} ${d.day}${p.isNotEmpty ? '، ${p.length} أهداف' : ''}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => sel = d),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSel ? MC.violet : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: today && !isSel ? Border.all(color: MC.violet, width: 1.5) : null,
                      boxShadow: MS.soft,
                    ),
                    child: Column(children: [
                      Text(_dayAr[i].substring(0, 2), style: TextStyle(fontSize: 11, color: isSel ? Colors.white70 : MC.muted)),
                      Text('${d.day}', style: display(17, weight: FontWeight.w800, color: isSel ? Colors.white : MC.ink)),
                      const SizedBox(height: 2),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        if (stamped) Icon(Icons.verified_rounded, size: 12, color: isSel ? Colors.white : MC.ok),
                        if (p.isNotEmpty)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(shape: BoxShape.circle, color: done ? MC.ok : (isSel ? Colors.white : MC.coral)),
                          ),
                      ]),
                    ]),
                  ),
                ),
              );
            }),
          ),
      ]),
      const SizedBox(height: 14),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('${_dayAr[sel.weekday - 1]} ${sel.day}/${sel.month}', style: display(18, weight: FontWeight.w800))),
            if (!isPast) FilledButton.tonalIcon(onPressed: () => add(selKey), icon: const Icon(Icons.add_rounded), label: const Tx('هدف')),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if (due > 0)
              ActionChip(
                avatar: const Icon(Icons.replay_circle_filled_rounded, size: 18, color: MC.mint),
                label: Text('$due كلمة للمراجعة'),
                onPressed: selKey == dayKey() ? () => openPage(context, 'المراجعة الذكية', const ReviewScreen()) : null,
              ),
            if (mins > 0) Pill('$mins دقيقة تعلّم', icon: Icons.timer_rounded),
            if (xp > 0) Pill('$xp نقطة', bg: MC.goldPale, fg: MC.goldDeep, icon: Icons.star_rounded),
            for (final t in tests) Pill('اختبار ${t['v']}%', bg: MC.skySoft, fg: MC.deep, icon: Icons.fact_check_rounded),
          ]),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Muted(isPast ? 'لا أهداف مسجّلة لهذا اليوم.' : 'لا أهداف بعد. أضف هدفًا أو وزّع خطة الأسبوع.', size: 13)
          else
            for (final (i, it) in items.indexed)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: it['done'] == true,
                onChanged: (_) => s.togglePlan(selKey, i),
                title: Text('${it['t']}',
                    style: TextStyle(decoration: it['done'] == true ? TextDecoration.lineThrough : null, color: it['done'] == true ? MC.muted : MC.ink)),
                secondary: IconButton(tooltip: 'احذف', onPressed: () => s.removePlan(selKey, i), icon: const Icon(Icons.close_rounded, size: 18)),
              ),
        ]),
      ),
      if (offset >= 0)
        OutlinedButton.icon(
          onPressed: offset == 0 ? fillFromPlan : null,
          icon: const Icon(Icons.auto_fix_high_rounded),
          label: const Tx('وزّع خطتي الأسبوعية على الأيام'),
        ),
      const SizedBox(height: 8),
      const Muted('💡 كل هدف تنجزه يمنحك نقطتين، ومواعيد مراجعة الكلمات تظهر تلقائيًا في يومها.', size: 12.5),
    ]);
  }
}
