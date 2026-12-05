import 'dart:async';

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'listen.dart';
import 'progress.dart';
import 'review.dart';
import 'speak.dart';
import 'stories.dart';
import 'studio.dart';
import 'write.dart';

// =====================================================================
// 🎯 جلسة اليوم ووضع التركيز: خطة بالدقائق حسب المدة المختارة،
// ووضع تركيز بشاشة هادئة بلا قوائم: الهدف الحالي، والمؤقّت، والنشاط التالي فقط.
// =====================================================================

class SessionItem {
  final String id, title;
  final IconData icon;
  final Color color;
  final int minutes;
  final Future<void> Function(BuildContext) open;
  const SessionItem(this.id, this.title, this.icon, this.color, this.minutes, this.open);
}

/// عناصر جلسة اليوم حسب مدتها، وأوّلها تمرين لأضعف مهارة
List<SessionItem> sessionItems(AppState s) {
  final m = s.settings.sessionMinutes;
  final review = SessionItem('review', 'راجع كلماتك', Icons.replay_circle_filled_rounded, MC.mint, 0,
      (c) => openPage(c, 'المراجعة الذكية', const ReviewScreen()));
  final quick = SessionItem('quick', 'درس سريع مع سُهيل', Icons.bolt_rounded, MC.peach, 0,
      (c) => openPage(c, 'درس سريع', const StudioScreen(start: 'quick')));
  final lesson = SessionItem('lesson', 'درس في موضوع تختاره', Icons.auto_stories_rounded, MC.violet, 0,
      (c) => openPage(c, 'مختبر سُهيل', const StudioScreen(start: 'lesson')));
  final listen = SessionItem('listen', 'استمع واكتب', Icons.headphones_rounded, MC.sky, 0,
      (c) => openPage(c, 'مختبر الاستماع', const ListenScreen()));
  final speak = SessionItem('speak', 'محادثة قصيرة', Icons.mic_rounded, MC.coral, 0,
      (c) => openPage(c, 'المحادثة', const SpeakScreen()));
  final write = SessionItem('write', 'اكتب وصحّح', Icons.edit_rounded, MC.goldDeep, 0,
      (c) => openPage(c, 'استوديو الكتابة', const WriteScreen()));
  final film = SessionItem('film', 'فيلم قصير', Icons.movie_filter_rounded, MC.teal, 0,
      (c) => openPage(c, 'القصص', const StoriesScreen()));
  // التمرين الموجّه لأضعف مهارة (إعادة ترتيب الجلسة حسب الأخطاء والضعف)
  final weak = s.weakestSkill;
  final weakItem = SessionItem('weak', 'تمرين لأضعف مهاراتك: ${AppState.skillAr[weak]}', Icons.healing_rounded, MC.coral, 0,
      (c) => openForSkill(c, weak));
  final plan = switch (m) {
    <= 5 => [(review, 2), (quick, 3)],
    <= 10 => [(review, 3), (weakItem, 4), (quick, 3)],
    <= 20 => [(review, 4), (weakItem, 6), (quick, 5), (film, 5)],
    _ => [(review, 5), (weakItem, 8), (lesson, 7), (speak, 5), (film, 5)],
  };
  // لا نكرّر النشاط نفسه إذا كانت أضعف مهارة هي ما بعدها
  return [
    for (final (it, mins) in plan) SessionItem(it.id, it.title, it.icon, it.color, mins, it.open),
  ];
}

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  late final List<SessionItem> items = sessionItems(AppScope.read(context));
  final done = <String>{};
  late int left = AppScope.read(context).settings.sessionMinutes * 60;
  Timer? t;
  bool running = false;

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void toggle() {
    if (running) {
      t?.cancel();
      setState(() => running = false);
      return;
    }
    setState(() => running = true);
    t = Timer.periodic(const Duration(seconds: 1), (x) {
      if (!mounted) return x.cancel();
      setState(() => left--);
      if (left <= 0) {
        x.cancel();
        setState(() => running = false);
        AppScope.read(context).addXp(15);
        snack(context, 'أتممت جلسة اليوم! +15 نقطة');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final next = items.where((i) => !done.contains(i.id)).toList();
    final total = AppScope.of(context).settings.sessionMinutes * 60;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF4FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.all(22), children: [
              Row(children: [
                IconButton(tooltip: 'إغلاق', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                const Spacer(),
                const Pill('وضع التركيز', bg: Colors.white, fg: MC.plum, icon: Icons.center_focus_strong_rounded),
              ]),
              const SizedBox(height: 10),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 210,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: 1 - left / total,
                        strokeWidth: 12,
                        backgroundColor: Colors.white,
                        valueColor: const AlwaysStoppedAnimation(MC.coral),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(mmss(left < 0 ? 0 : left), textDirection: TextDirection.ltr, style: display(40, weight: FontWeight.w800)),
                      TextButton.icon(
                        onPressed: toggle,
                        icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        label: Text(running ? 'إيقاف مؤقّت' : 'ابدأ'),
                      ),
                    ]),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              if (next.isEmpty)
                Panel(
                  gradient: MG.candy,
                  child: Column(children: [
                    const Sohail(size: 80, talking: true),
                    Tx('أنهيت كل أنشطة جلستك!', style: display(20, weight: FontWeight.w800)),
                  ]),
                )
              else ...[
                const Tx('الآن', style: TextStyle(color: MC.muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () async {
                      if (!running) toggle();
                      await next.first.open(context);
                      if (mounted) setState(() => done.add(next.first.id));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(children: [
                        CircleAvatar(radius: 28, backgroundColor: next.first.color.withValues(alpha: 0.15), child: Icon(next.first.icon, color: next.first.color, size: 30)),
                        const SizedBox(width: 14),
                        Expanded(child: Text(next.first.title, style: display(19, weight: FontWeight.w800))),
                        Pill('${next.first.minutes} د', bg: MC.bg, fg: next.first.color),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                for (final i in items)
                  CheckboxListTile(
                    value: done.contains(i.id),
                    onChanged: (v) => setState(() => v == true ? done.add(i.id) : done.remove(i.id)),
                    title: Text(i.title, style: TextStyle(decoration: done.contains(i.id) ? TextDecoration.lineThrough : null)),
                    secondary: Icon(i.icon, color: i.color),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
