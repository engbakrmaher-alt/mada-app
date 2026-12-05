import 'package:flutter/material.dart';

// =====================================================================
// 🎁 المكافآت: كلما جمعت نقاطًا فُتح لك محتوى إضافي
// النقاط لا تُخصم: يكفي أن يصل مجموعك إلى الحدّ المطلوب لتفتح المكافأة.
// =====================================================================

class Reward {
  final String id, title, desc;
  final int xp;
  final IconData icon;
  const Reward(this.id, this.title, this.desc, this.xp, this.icon);
}

const rewards = [
  Reward('story_oasis', 'قصة «سرّ الواحة»', 'قصة تفاعلية بثلاث نهايات في الصحراء', 150, Icons.auto_stories_rounded),
  Reward('challenge_pro', 'تحدّي الخبير', 'تحدٍّ رابع كل أسبوع بمكافأة مضاعفة', 300, Icons.emoji_events_rounded),
  Reward('story_robot', 'قصة «الروبوت الذي أراد إجازة»', 'قصة تفاعلية طريفة بثلاث نهايات', 450, Icons.smart_toy_rounded),
  Reward('reading_academic', 'نصوص أكاديمية C1–C2', 'نصّان أكاديميان مع أسئلة فهم عميقة', 600, Icons.school_rounded),
  Reward('cert_gold', 'إطار ذهبي للشهادات', 'شهاداتك تظهر بإطار ذهبي فاخر', 1000, Icons.workspace_premium_rounded),
];

Reward? rewardById(String id) {
  for (final r in rewards) {
    if (r.id == id) return r;
  }
  return null;
}
