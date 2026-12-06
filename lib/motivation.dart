import 'state.dart';

// =====================================================================
// 🌳 شجرة الإنجاز و🏅 تحدي الشهر: منطق خالص يُختبر بسهولة
// =====================================================================

/// الأيام التي تعلّم فيها المتعلّم (دقائق أو مهام مختومة)
Set<String> activeDays(AppState s) => {
      ...s.days,
      for (final e in s.minutesLog.entries)
        if (e.value > 0) e.key,
    };

class TreeState {
  final int stage; // 0 بذرة … 6 شجرة مثمرة
  final bool wilting; // انقطع أكثر من يومين
  final int days;
  final int toNext; // أيام حتى المرحلة التالية
  const TreeState(this.stage, this.wilting, this.days, this.toNext);

  static const names = ['بذرة', 'برعم', 'نبتة صغيرة', 'شتلة', 'شجرة', 'شجرة مزهرة', 'شجرة مثمرة'];
  static const thresholds = [0, 1, 3, 7, 15, 30, 60];
  String get name => names[stage];
}

TreeState treeOf(AppState s, [DateTime? now]) {
  final days = activeDays(s);
  final n = days.length;
  var stage = 0;
  for (var i = 0; i < TreeState.thresholds.length; i++) {
    if (n >= TreeState.thresholds[i]) stage = i;
  }
  final today = now ?? DateTime.now();
  var wilting = n > 0;
  for (var k = 0; k <= 2; k++) {
    if (days.contains(dayKey(today.subtract(Duration(days: k))))) {
      wilting = false;
      break;
    }
  }
  final toNext = stage == 6 ? 0 : TreeState.thresholds[stage + 1] - n;
  return TreeState(stage, wilting, n, toNext);
}

class MonthChallenge {
  final String id, title, desc, emoji;
  final int goal, progress;
  const MonthChallenge(this.id, this.title, this.desc, this.emoji, this.goal, this.progress);
  bool get done => progress >= goal;
  double get ratio => goal == 0 ? 0 : (progress / goal).clamp(0, 1).toDouble();
  String badgeKey(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}:$id';
}

/// تحدي هذا الشهر: يتبدّل كل شهر بين أربعة مواضيع
MonthChallenge monthChallenge(AppState s, [DateTime? now]) {
  final d = now ?? DateTime.now();
  final prefix = '${d.year}-${d.month.toString().padLeft(2, '0')}';
  bool inMonth(Object? day) => '$day'.startsWith(prefix);
  int skillCount(String k) => s.skillLog.where((e) => e['k'] == k && inMonth(e['d'])).length;
  switch (d.month % 4) {
    case 0:
      return MonthChallenge('vocab', 'شهر المفردات', 'احفظ ٦٠ كلمة جديدة هذا الشهر', '📚', 60, s.words.where((w) => inMonth(w.date)).length);
    case 1:
      return MonthChallenge('listen', 'شهر الاستماع', 'أكمل ١٥ تمرين استماع أو فيلمًا', '🎧', 15, skillCount('listen'));
    case 2:
      return MonthChallenge('speak', 'شهر المحادثة', 'أكمل ١٢ محادثة أو مكالمة مع سُهيل', '🗣️', 12, skillCount('speak'));
    default:
      return MonthChallenge('streak', 'شهر الثبات', 'تعلّم ٢٠ يومًا هذا الشهر', '🔥', 20, activeDays(s).where(inMonth).length);
  }
}
