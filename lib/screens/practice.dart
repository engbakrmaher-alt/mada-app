import 'package:flutter/material.dart';

import '../placement_data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../characters.dart';
import '../sections.dart';
import 'placement.dart';
import 'journey.dart' show JourneyCard;

/// كل التمارين في مكان واحد.
class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key});

  static Future<void> placement(BuildContext context) async {
    final s = AppScope.read(context);
    final lvl = await openPage<String>(context, 'اختبار المستوى', const PlacementScreen());
    if (lvl == null || !context.mounted) return;
    s.saveProfile((s.profile ?? Profile()).copy()..level = lvl);
    snack(context, 'تم تحديث مستواك: ${levelAr[lvl]}');
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(padding: const EdgeInsets.fromLTRB(18, 8, 18, 40), children: [
      const JourneyCard(),
      const SizedBox(height: 10),
      const Panel(
        color: MC.goldPale,
        padding: EdgeInsets.all(12),
        child: Tx('🧭 الطريقة: ابدأ دائمًا من «رحلتي» (الجزء ١) وانتهِ بها. الأجزاء من ٢ إلى ٦ للتعمّق والمتعة والمتابعة.', style: TextStyle(fontWeight: FontWeight.w700, height: 1.6)),
      ),
      for (final (name, list) in learnParts(context)) ...[
        const SizedBox(height: 22),
        SectionTitle(name),
        if (learnPartHints[name] != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Muted(learnPartHints[name]!)),
        SectionGrid(list),
      ],
    ]);
  }
}
