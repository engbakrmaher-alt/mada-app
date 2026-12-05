import 'state.dart';

// =====================================================================
// 📊 التقرير الأسبوعي: يقارن هذا الأسبوع بالذي قبله، ويستخرج نقاط الضعف
// من سجلّ الأخطاء ودرجات المهارات، ثم يقترح خطة للأسبوع القادم.
// منطق خالص (بلا واجهة) حتى يُختبر بسهولة.
// =====================================================================

class WeeklyReport {
  final int minutes, minutesPrev, xp, xpPrev, activeDays, newWords, reviews;
  final Map<String, double> skills; // متوسط درجات المهارة هذا الأسبوع
  final Map<String, double> skillsPrev;
  final List<(String, int)> weakPoints; // (وصف، عدد مرات الخطأ)
  final String weakestSkill;
  final List<(int, String)> plan; // (بعد كم يوم، المهمة)
  const WeeklyReport({
    required this.minutes,
    required this.minutesPrev,
    required this.xp,
    required this.xpPrev,
    required this.activeDays,
    required this.newWords,
    required this.reviews,
    required this.skills,
    required this.skillsPrev,
    required this.weakPoints,
    required this.weakestSkill,
    required this.plan,
  });

  /// نسبة التغيّر بين أسبوعين (null إن لم يكن هناك أسبوع سابق)
  static int? change(num now, num prev) => prev <= 0 ? null : ((now - prev) / prev * 100).round();
}

const _typeAr = {
  'grammar': 'القواعد',
  'vocab': 'المفردات',
  'speak': 'المحادثة',
  'write': 'الكتابة',
  'listen': 'الاستماع',
  'read': 'القراءة',
};

const _skillTask = {
  'listen': 'استمع إلى فيلم قصير من «القصص والأفلام» وأجب عن أسئلته',
  'read': 'اقرأ نصًّا من «القراءة» واحفظ ٥ كلمات جديدة منه',
  'write': 'اكتب فقرة قصيرة في «الكتابة» وراجع التصحيح',
  'speak': 'تحدّث مع سُهيل ١٠ دقائق في «المحادثة»',
  'grammar': 'ادرس درسًا واحدًا في «القواعد» وحلّ تمارينه',
  'vocab': 'راجع كلماتك في «المراجعة» (أو المراجعة الصوتية)',
};

WeeklyReport buildWeeklyReport(AppState s, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  List<String> range(int from, int to) => [for (var i = from; i < to; i++) dayKey(today.subtract(Duration(days: i)))];
  final thisWeek = range(0, 7).toSet(), prevWeek = range(7, 14).toSet();

  int sum(Map<String, int> m, Set<String> days) => m.entries.where((e) => days.contains(e.key)).fold(0, (a, e) => a + e.value);

  Map<String, double> skillAvg(Set<String> days) {
    final out = <String, double>{};
    for (final k in AppState.skills) {
      final v = s.skillLog.where((e) => e['k'] == k && days.contains('${e['d']}')).map((e) => (e['v'] as num).toDouble()).toList();
      if (v.isNotEmpty) out[k] = v.reduce((a, b) => a + b) / v.length;
    }
    return out;
  }

  // نقاط الضعف: أكثر الأخطاء تكرارًا هذا الأسبوع، مجمّعة بالملاحظة أو بالنوع
  final counts = <String, int>{};
  for (final m in s.mistakes) {
    if (!thisWeek.contains('${m['d']}')) continue;
    final type = '${m['t']}';
    final note = '${m['n'] ?? ''}'.trim();
    final label = note.isNotEmpty && note.length <= 60 ? '${_typeAr[type] ?? type}: $note' : (_typeAr[type] ?? type);
    counts[label] = (counts[label] ?? 0) + 1;
  }
  final weak = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  final skills = skillAvg(thisWeek);
  // أضعف مهارة: الأقل درجة هذا الأسبوع، أو التي لم تُمارس، أو الأضعف عمومًا
  var weakest = s.weakestSkill;
  final untouched = AppState.skills.where((k) => !skills.containsKey(k)).toList();
  if (skills.isNotEmpty) {
    final low = (skills.entries.toList()..sort((a, b) => a.value.compareTo(b.value))).first;
    weakest = low.value < 60 || untouched.isEmpty ? low.key : untouched.first;
  } else if (untouched.isNotEmpty) {
    weakest = untouched.first;
  }

  // الخطة: المهارة الأضعف ثلاث مرات، ومراجعة الكلمات، ونقطة الضعف الأولى، ومهارة لم تُمارس
  final plan = <(int, String)>[
    (1, _skillTask[weakest]!),
    (2, 'راجع كلماتك المستحقة في «المراجعة»'),
    (3, _skillTask[weakest]!),
    if (weak.isNotEmpty) (4, 'اطلب من المدرّس شرح: ${weak.first.key}'),
    if (untouched.where((k) => k != weakest).isNotEmpty) (5, _skillTask[untouched.firstWhere((k) => k != weakest)]!),
    (6, _skillTask[weakest]!),
    (7, 'خذ اختبارًا قصيرًا من «الاختبارات» لتقيس تقدّمك'),
  ];

  return WeeklyReport(
    minutes: sum(s.minutesLog, thisWeek),
    minutesPrev: sum(s.minutesLog, prevWeek),
    xp: sum(s.xpLog, thisWeek),
    xpPrev: sum(s.xpLog, prevWeek),
    activeDays: s.days.where(thisWeek.contains).length,
    newWords: s.words.where((w) => thisWeek.contains(w.date)).length,
    reviews: s.skillLog.where((e) => e['src'] == 'review' && thisWeek.contains('${e['d']}')).length,
    skills: skills,
    skillsPrev: skillAvg(prevWeek),
    weakPoints: [for (final e in weak.take(5)) (e.key, e.value)],
    weakestSkill: weakest,
    plan: plan,
  );
}
