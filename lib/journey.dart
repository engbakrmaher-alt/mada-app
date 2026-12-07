import 'journey_data.dart';
import 'placement_data.dart' show levelOrder;

// =====================================================================
// 🧭 منطق «رحلتي»: ما الخطوة التالية؟ كم بقي؟ ما خطة اليوم؟
// دوال صافية (بلا واجهة) حتى تُختبر بسهولة.
// =====================================================================

String stepKey(String lv, int unit, String step) => '$lv:$unit:$step';
String examKey(String lv) => '$lv:exam';

bool stepDone(Map<String, int> p, String lv, int u, String step) {
  final v = p[stepKey(lv, u, step)];
  if (v == null) return false;
  return step == 'test' ? v >= journeyPass : true;
}

bool unitDone(Map<String, int> p, String lv, int u) => stepDone(p, lv, u, 'test');

/// الوحدة مفتوحة إن كانت الأولى أو أُنجزت التي قبلها
bool unitOpen(Map<String, int> p, String lv, int u) => u == 0 || unitDone(p, lv, u - 1);

/// الخطوة مفتوحة إن كانت الوحدة مفتوحة والخطوة السابقة منجزة
bool stepOpen(Map<String, int> p, String lv, int u, int i) => unitOpen(p, lv, u) && (i == 0 || stepDone(p, lv, u, journeySteps[i - 1].$1));

int unitStepsDone(Map<String, int> p, String lv, int u) => journeySteps.where((s) => stepDone(p, lv, u, s.$1)).length;

/// أول خطوة لم تُنجز في المستوى: (الوحدة، رقم الخطوة) — أو null إن اكتملت الوحدات كلها
(int, int)? nextStep(Map<String, int> p, String lv) {
  final n = journeyUnits[lv]?.length ?? 0;
  for (var u = 0; u < n; u++) {
    for (var i = 0; i < journeySteps.length; i++) {
      if (!stepDone(p, lv, u, journeySteps[i].$1)) return (u, i);
    }
  }
  return null;
}

bool examPassed(Map<String, int> p, String lv) => (p[examKey(lv)] ?? 0) >= journeyPass;

/// نسبة إنجاز المستوى (0–1)، والاختبار النهائي يعدّ خطوة
double levelProgress(Map<String, int> p, String lv) {
  final n = journeyUnits[lv]?.length ?? 0;
  final total = n * journeySteps.length + 1;
  var done = examPassed(p, lv) ? 1 : 0;
  for (var u = 0; u < n; u++) {
    done += unitStepsDone(p, lv, u);
  }
  return total == 0 ? 0 : done / total;
}

/// الدقائق المتبقية لإنهاء المستوى (تقديرية)
int remainingMinutes(Map<String, int> p, String lv) {
  final n = journeyUnits[lv]?.length ?? 0;
  var m = examPassed(p, lv) ? 0 : 20;
  for (var u = 0; u < n; u++) {
    for (final s in journeySteps) {
      if (!stepDone(p, lv, u, s.$1)) m += s.$4;
    }
  }
  return m;
}

/// أسابيع تقديرية لإنهاء المستوى بخطتك
double weeksLeft(Map<String, int> p, String lv, int minutesPerDay, int daysPerWeek) {
  final per = minutesPerDay * daysPerWeek;
  return per <= 0 ? double.infinity : remainingMinutes(p, lv) / per;
}

String? nextLevel(String lv) {
  final i = levelOrder.indexOf(lv);
  return i < 0 || i >= levelOrder.length - 1 ? null : levelOrder[i + 1];
}

/// عنصر في خطة اليوم
class PlanItem {
  final String kind; // review | step | exam | practice | fun
  final String title;
  final String emoji;
  final int minutes;
  final int unit, step;
  const PlanItem(this.kind, this.title, this.emoji, this.minutes, {this.unit = -1, this.step = -1});
  String get id => kind == 'step' ? '$kind:$unit:$step' : kind;
}

/// خطة اليوم بالترتيب: إحماء بالمراجعة ← خطوات الرحلة ← تدريب أضعف مهارة ← ختام ممتع
List<PlanItem> dailyPlan(Map<String, int> p, String lv, int minutes, {int dueWords = 0, String weakAr = ''}) {
  final items = <PlanItem>[];
  var left = minutes;
  if (dueWords > 0) {
    final m = minutes >= 30 ? 5 : 3;
    items.add(PlanItem('review', 'إحماء: راجع $dueWords كلمة مستحقة', '🔥', m));
    left -= m;
  }
  final units = journeyUnits[lv] ?? const [];
  var cur = nextStep(p, lv);
  var guard = 0;
  while (cur != null && guard++ < 20) {
    final (u, i) = cur;
    final st = journeySteps[i];
    if (left < st.$4 && items.any((x) => x.kind == 'step')) break;
    items.add(PlanItem('step', '${st.$2}: ${units[u].topicAr}', st.$3, st.$4, unit: u, step: i));
    left -= st.$4;
    // الخطوة التالية افتراضيًا (كأن هذه أُنجزت)
    cur = i + 1 < journeySteps.length ? (u, i + 1) : (u + 1 < units.length ? (u + 1, 0) : null);
    if (left <= 0) break;
  }
  if (cur == null && nextStep(p, lv) == null && !examPassed(p, lv)) {
    items.add(const PlanItem('exam', 'اختبار نهاية المستوى', '🏆', 20));
    left -= 20;
  }
  if (left >= 10 && weakAr.isNotEmpty) {
    items.add(PlanItem('practice', 'تدريب إضافي: $weakAr (أضعف مهاراتك)', '🎯', 8));
    left -= 8;
  }
  if (left >= 4) items.add(const PlanItem('fun', 'ختام ممتع: لعبة قصيرة', '🎡', 4));
  return items;
}
