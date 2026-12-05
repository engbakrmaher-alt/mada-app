import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'progress.dart';
import 'speak.dart';
import 'vocab.dart';

// =====================================================================
// 🎉 الفعاليات الموسمية (6.9): سفر، دراسة، عمل، ثقافة، رمضان
// كل فعالية لها مدة، وثلاث مهام بمكافآت، ونشاطات مقترحة على موضوعها.
// =====================================================================

class EventTask {
  final String id, type, label;
  final int need, xp;
  const EventTask(this.id, this.type, this.need, this.label, this.xp);
}

class SeasonEvent {
  final String id, title, desc, emoji, speak; // speak: موقف المحادثة المقترح
  final Color color;
  final DateTime from, to;
  final List<EventTask> tasks;
  const SeasonEvent(this.id, this.title, this.desc, this.emoji, this.color, this.from, this.to, this.speak, this.tasks);
  bool activeOn(DateTime d) => !d.isBefore(from) && d.isBefore(to.add(const Duration(days: 1)));
}

/// بداية رمضان التقريبية (قد تختلف يومًا حسب رؤية الهلال)
const _ramadan = {2026: (2, 18), 2027: (2, 8), 2028: (1, 28), 2029: (1, 16), 2030: (1, 6)};

List<SeasonEvent> eventsFor(int y) {
  final r = _ramadan[y];
  return [
    SeasonEvent('newyear$y', 'الإنجليزية للعمل', 'بداية عام جديد: جهّز سيرتك ومقابلاتك ورسائل عملك.', '💼', MC.deep,
        DateTime(y, 1, 1), DateTime(y, 1, 31), 'interview', const [
      EventTask('speak', 'speak', 3, 'أجرِ ٣ محادثات (جرّب المقابلة)', 60),
      EventTask('write', 'write', 2, 'اكتب رسالتي عمل أو سيرة ذاتية', 60),
      EventTask('words', 'words', 20, 'احفظ ٢٠ كلمة من مفردات العمل', 50),
    ]),
    if (r != null)
      SeasonEvent('ramadan$y', 'تحدّي رمضان', 'جلسة قصيرة كل ليلة بعد الإفطار، ومفردات الكرم والعائلة والعادات.', '🌙', MC.goldDeep,
          DateTime(y, r.$1, r.$2), DateTime(y, r.$1, r.$2 + 29), 'small', const [
        EventTask('review', 'review', 60, 'راجع ٦٠ كلمة خلال الشهر', 80),
        EventTask('lesson', 'lesson', 8, 'أنهِ ٨ دروس أو اختبارات قصيرة', 80),
        EventTask('read', 'read', 4, 'اقرأ أو لخّص ٤ نصوص', 70),
      ]),
    SeasonEvent('culture$y', 'شهر الثقافة', 'أفلام وقصص ونصوص عن عادات الشعوب واحتفالاتها.', '🌍', MC.violet,
        DateTime(y, 4, 1), DateTime(y, 4, 30), 'free', const [
      EventTask('film', 'film', 3, 'شاهد ٣ أفلام قصيرة', 60),
      EventTask('read', 'read', 3, 'اقرأ ٣ نصوص', 60),
      EventTask('speak', 'speak', 3, 'تحدّث ٣ مرات عن ثقافتك', 60),
    ]),
    SeasonEvent('travel$y', 'موسم السفر', 'المطار والفندق والمطعم والاتجاهات: استعد لرحلتك الصيفية.', '✈️', MC.teal,
        DateTime(y, 6, 15), DateTime(y, 8, 31), 'travel', const [
      EventTask('speak', 'speak', 5, 'أجرِ ٥ محادثات (الفندق، المطعم…)', 80),
      EventTask('listen', 'listen', 4, 'أنهِ ٤ تمارين استماع', 60),
      EventTask('words', 'words', 30, 'احفظ ٣٠ كلمة للسفر', 60),
    ]),
    SeasonEvent('school$y', 'العودة إلى الدراسة', 'القراءة الأكاديمية والتلخيص والكتابة المنظّمة.', '🎒', MC.coral,
        DateTime(y, 9, 1), DateTime(y, 10, 15), 'present', const [
      EventTask('read', 'read', 4, 'اقرأ أو لخّص ٤ نصوص', 70),
      EventTask('write', 'write', 3, 'اكتب ٣ فقرات أو مقالات', 70),
      EventTask('test', 'test', 2, 'أنهِ اختبارين من مركز الاختبارات', 60),
    ]),
    SeasonEvent('yearend$y', 'ختام العام', 'قِس تقدّمك هذا العام، وراجع كل ما تعلّمت.', '🎆', MC.plum,
        DateTime(y, 12, 1), DateTime(y, 12, 31), 'free', const [
      EventTask('test', 'test', 2, 'أجرِ اختبارين لقياس مستواك', 70),
      EventTask('review', 'review', 50, 'راجع ٥٠ كلمة', 70),
      EventTask('speak', 'speak', 3, 'أجرِ ٣ محادثات', 60),
    ]),
  ];
}

/// الفعاليات الجارية الآن
List<SeasonEvent> activeEvents([DateTime? now]) {
  final d = now ?? DateTime.now();
  final t = DateTime(d.year, d.month, d.day);
  return [...eventsFor(d.year - 1), ...eventsFor(d.year)].where((e) => e.activeOn(t)).toList();
}

/// الفعالية القادمة
SeasonEvent? nextEvent([DateTime? now]) {
  final d = now ?? DateTime.now();
  final all = [...eventsFor(d.year), ...eventsFor(d.year + 1)].where((e) => e.from.isAfter(d)).toList()
    ..sort((a, b) => a.from.compareTo(b.from));
  return all.isEmpty ? null : all.first;
}

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = activeEvents();
    final next = nextEvent();
    return PageBody(children: [
      Panel(
        gradient: MG.candy,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('الفعاليات الموسمية', style: display(22, weight: FontWeight.w800)),
          const Tx('فعاليات لها موعد، ومهام بموضوعها ومكافآت تُستلم مرة واحدة.', style: TextStyle(color: MC.body, height: 1.6, fontSize: 13.5)),
        ]),
      ),
      if (now.isEmpty)
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tx('لا توجد فعالية جارية الآن.', style: TextStyle(fontWeight: FontWeight.w800)),
            if (next != null) Muted('القادمة: ${next.emoji} ${next.title}، تبدأ في ${dayKey(next.from)}.', size: 13),
          ]),
        ),
      for (final e in now) EventCard(event: e, state: s),
      const SectionTitle('تقويم الفعاليات'),
      for (final e in eventsFor(DateTime.now().year))
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            Text(e.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${dayKey(e.from)} ← ${dayKey(e.to)}', textDirection: TextDirection.ltr, style: const TextStyle(color: MC.muted, fontSize: 12)),
              ]),
            ),
            if (e.activeOn(DateTime.now())) const Pill('جارية', bg: MC.mintSoft, fg: MC.ok),
          ]),
        ),
      const Muted('🌙 موعد رمضان تقريبي وقد يختلف يومًا حسب رؤية الهلال.', size: 12),
    ]);
  }
}

class EventCard extends StatelessWidget {
  final SeasonEvent event;
  final AppState state;
  const EventCard({super.key, required this.event, required this.state});

  @override
  Widget build(BuildContext context) {
    final e = event;
    final s = state;
    final left = e.to.difference(DateTime.now()).inDays + 1;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26), boxShadow: MS.soft, border: Border.all(color: e.color.withValues(alpha: 0.4), width: 1.5)),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(e.emoji, style: const TextStyle(fontSize: 38)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.title, style: display(19, weight: FontWeight.w800, color: e.color)),
              Text(e.desc, style: const TextStyle(color: MC.body, fontSize: 13, height: 1.5)),
            ]),
          ),
          Pill('باقٍ $left يومًا', bg: e.color.withValues(alpha: 0.12), fg: e.color),
        ]),
        const SizedBox(height: 10),
        for (final t in e.tasks)
          Builder(builder: (_) {
            final got = s.countSince(t.type, e.from);
            final done = got >= t.need;
            final id = '${e.id}_${t.id}';
            final claimed = s.isEventClaimed(id);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: done ? MC.ok : MC.muted, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(t.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (got / t.need).clamp(0, 1).toDouble(),
                        minHeight: 7,
                        backgroundColor: MC.line,
                        valueColor: AlwaysStoppedAnimation(e.color),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 10),
                if (claimed)
                  const Pill('استُلمت', bg: MC.mintSoft, fg: MC.ok, icon: Icons.check_rounded)
                else if (done)
                  FilledButton(onPressed: () => s.claimEvent(id, t.xp), child: Text('+${t.xp}'))
                else
                  Text('${got.clamp(0, t.need)}/${t.need}', style: const TextStyle(color: MC.muted)),
              ]),
            );
          }),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(
            avatar: const Icon(Icons.mic_rounded, size: 18),
            label: const Tx('محادثة بموضوع الفعالية'),
            onPressed: () => openPage(context, 'استوديو المحادثة', SpeakScreen(scenarioId: e.speak)),
          ),
          ActionChip(
            avatar: const Icon(Icons.style_rounded, size: 18),
            label: const Tx('مفردات'),
            onPressed: () => openPage(context, 'مركز المفردات', const VocabScreen()),
          ),
          ActionChip(
            avatar: const Icon(Icons.insights_rounded, size: 18),
            label: const Tx('خطتي'),
            onPressed: () => openPage(context, 'مركز التقدّم', const ProgressScreen()),
          ),
        ]),
      ]),
    );
  }
}
