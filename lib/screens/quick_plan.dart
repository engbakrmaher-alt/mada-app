import 'package:flutter/material.dart';

import '../labs.dart';
import '../prompts.dart' show Scenario;
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'audio_labs.dart';
import 'call.dart';
import 'labs.dart';
import 'review.dart';
import 'stories.dart';

// =====================================================================
// ⏳ «عندي دقائق قليلة»: تختار وقتك المتاح، فيرتّب لك أهم ما يفيدك الآن
// =====================================================================

class QuickPlanScreen extends StatefulWidget {
  const QuickPlanScreen({super.key});
  @override
  State<QuickPlanScreen> createState() => _QuickPlanScreenState();
}

class _QuickPlanScreenState extends State<QuickPlanScreen> {
  int minutes = 10;

  /// (دقائق، عنوان، أيقونة، شاشة)
  List<(int, String, String, Widget Function())> _plan(AppState s) {
    final due = s.dueWords().length;
    final weak = s.weakestSkill;
    final all = <(int, String, String, Widget Function())>[
      if (due > 0) (due > 15 ? 4 : 2, 'راجع $due كلمة مستحقة', '🔁', () => const ReviewScreen()),
      (2, 'تمارين ومضة', '⚡', () => LabScreen(lab: labs.firstWhere((l) => l.id == 'micro'))),
      if (weak == 'speak' || weak == 'listen') (3, 'وضع الظل: ٣ جمل', '🗣️', () => const ShadowingScreen()),
      (5, 'مكالمة قصيرة مع سُهيل', '📞', () => const CallScreen(scenario: Scenario('quick', 'مكالمة سريعة', 'a short, friendly 5-minute chat about the learner\'s day', "Hi! Quick chat? How's your day going so far?"))),
      if (weak == 'write') (5, 'اكتب مذكرات اليوم', '📔', () => LabScreen(lab: labs.firstWhere((l) => l.id == 'message'))),
      (8, 'فيلم قصير بترجمة', '🎬', () => const StoriesScreen()),
      (4, 'إملاء متدرّج السرعة', '⏩', () => const SpeedDictationScreen()),
    ];
    final out = <(int, String, String, Widget Function())>[];
    var left = minutes;
    for (final a in all) {
      if (a.$1 <= left) {
        out.add(a);
        left -= a.$1;
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final plan = _plan(s);
    return PageBody(children: [
      Tx('كم دقيقة عندك الآن؟', style: display(20)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final m in const [3, 5, 10, 15, 20, 30]) ChoiceChip(label: Tx('$m دقائق'), selected: minutes == m, onSelected: (_) => setState(() => minutes = m)),
      ]),
      const SizedBox(height: 16),
      Tx('خطتك لـ$minutes دقائق (مرتّبة حسب الأهم لك الآن):', style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      for (final (i, a) in plan.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              leading: CircleAvatar(backgroundColor: MC.coralSoft, child: Text(a.$3, style: const TextStyle(fontSize: 20))),
              title: Tx('${i + 1}. ${a.$2}', style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: Tx('${a.$1} د', style: const TextStyle(color: MC.muted)),
              onTap: () => openPage(context, a.$2, a.$4()),
            ),
          ),
        ),
    ]);
  }
}
