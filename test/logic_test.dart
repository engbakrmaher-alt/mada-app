import 'package:flutter_test/flutter_test.dart';
import 'package:lisan/placement_data.dart';
import 'package:lisan/screens/voice_review.dart';
import 'package:lisan/state.dart';
import 'package:lisan/updater.dart';
import 'package:lisan/weekly_report.dart';
import 'package:lisan/word_of_day.dart';

void main() {
  group('التحديث', () {
    test('يقارن أرقام الإصدارات', () {
      expect(isNewer('v0.16.0', '0.15.0'), isTrue);
      expect(isNewer('0.15.0', '0.15.0'), isFalse);
      expect(isNewer('0.9.9', '0.15.0'), isFalse);
      expect(isNewer('1.0.0', '0.99.9'), isTrue);
    });
  });

  group('اختبار المستوى التكيّفي', () {
    test('من يجيب كل شيء صوابًا يصل إلى C2', () {
      final t = AdaptivePlacement(start: 'b1');
      while (!t.done) {
        t.answer(t.current!.answer);
      }
      expect(t.result, 'c2');
      expect(t.count, lessThanOrEqualTo(AdaptivePlacement.maxQuestions));
    });

    test('من يخطئ في كل شيء يبدأ من التمهيدي', () {
      final t = AdaptivePlacement(start: 'b1');
      while (!t.done) {
        t.answer((t.current!.answer + 1) % 4);
      }
      expect(t.result, 'pa1');
    });

    test('من يتقن B1 فقط يحصل على B1', () {
      final t = AdaptivePlacement(start: 'a2');
      const order = AdaptivePlacement.levels;
      while (!t.done) {
        final q = t.current!;
        final ok = order.indexOf(q.level) <= order.indexOf('b1');
        t.answer(ok ? q.answer : (q.answer + 1) % 4);
      }
      expect(t.result, 'b1');
    });

    test('لا يتكرر سؤال', () {
      final t = AdaptivePlacement();
      final seen = <PQ>{};
      while (!t.done) {
        expect(seen.add(t.current!), isTrue);
        t.answer(0);
      }
    });
  });

  group('المراجعة الصوتية', () {
    test('يطابق المعنى رغم «ال» والهمزات والتشكيل', () {
      expect(arabicMatches('الرحلة', 'رحلة'), isTrue);
      expect(arabicMatches('إنجاز', 'انجاز، تحقيق'), isTrue);
      expect(arabicMatches('تحقيق', 'إنجاز، تحقيق'), isTrue);
      expect(arabicMatches('سيارة', 'رحلة'), isFalse);
      expect(arabicMatches('', 'رحلة'), isFalse);
    });
  });

  group('التقرير الأسبوعي', () {
    test('يعمل مع متعلّم جديد ويقترح خطة', () {
      final r = buildWeeklyReport(AppState());
      expect(r.minutes, 0);
      expect(r.plan, isNotEmpty);
      expect(AppState.skills, contains(r.weakestSkill));
    });

    test('يحسب الدقائق ونقاط الضعف لهذا الأسبوع فقط', () {
      final s = AppState();
      final now = DateTime(2026, 12, 5);
      s.minutesLog = {dayKey(now): 20, dayKey(now.subtract(const Duration(days: 2))): 10, dayKey(now.subtract(const Duration(days: 9))): 30};
      s.mistakes = [
        {'t': 'grammar', 'w': 'a', 'r': 'b', 'n': 'المضارع التام', 'd': dayKey(now)},
        {'t': 'grammar', 'w': 'c', 'r': 'd', 'n': 'المضارع التام', 'd': dayKey(now)},
        {'t': 'vocab', 'w': 'x', 'r': 'y', 'n': '', 'd': dayKey(now.subtract(const Duration(days: 20)))},
      ];
      final r = buildWeeklyReport(s, now: now);
      expect(r.minutes, 30);
      expect(r.minutesPrev, 30);
      expect(r.weakPoints.first.$2, 2);
      expect(r.weakPoints.length, 1);
    });
  });

  test('كلمة اليوم لمتعلّم جديد من القائمة المدمجة', () {
    final (w, ar, _) = wordOfDay(AppState(), DateTime(2026, 12, 5));
    expect(w, isNotEmpty);
    expect(ar, isNotEmpty);
  });

  test('نسبة التغيّر بين أسبوعين', () {
    expect(WeeklyReport.change(150, 100), 50);
    expect(WeeklyReport.change(50, 0), isNull);
  });
}
