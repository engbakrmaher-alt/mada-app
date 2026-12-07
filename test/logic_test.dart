import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:lisan/diff.dart';
import 'package:lisan/extras.dart';
import 'package:lisan/three/engine.dart';
import 'package:lisan/three/models.dart';
import 'package:lisan/widgets.dart' show answerIndex;
import 'package:lisan/journey.dart';
import 'package:lisan/journey_data.dart';
import 'package:lisan/placement_data.dart' show levelOrder;
import 'package:lisan/reminders.dart' show reminderMessage;
import 'package:lisan/screens/kids_play.dart' show riddles, opposites, animalSounds, stickerPool, allKidWords;
import 'package:lisan/world_data.dart';
import 'package:lisan/screens/world.dart' show cityVisible, nextDifficulty, WorldStore;
import 'package:lisan/screens/explorer.dart' show makeRoute;
import 'package:lisan/screens/career_sim.dart' show applyEffects;
import 'package:lisan/screens/characters_world.dart' show friendship;
import 'package:lisan/screens/learning_intel.dart' show weeksToNext, readiness, SkillMapScreen;
import 'dart:math' as math;
import 'package:lisan/speech_log.dart';
import 'package:lisan/theater_data.dart';
import 'package:lisan/screens/theater.dart' show maskLine, actorTitle;
import 'package:lisan/screens/audio_labs.dart';
import 'package:lisan/screens/teacher_tools.dart' show classSkillAverages;
import 'package:lisan/motivation.dart';
import 'package:lisan/screens/ielts_plan.dart';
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

    test('النسخ التجريبية', () {
      expect(isNewer('v0.17.0-beta.1', '0.16.0'), isTrue);
      expect(isNewer('0.17.0', '0.17.0-beta.3'), isTrue);
      expect(isNewer('0.17.0-beta.3', '0.17.0'), isFalse);
      expect(isNewer('0.17.0-beta.3', '0.17.0-beta.2'), isTrue);
    });

    test('يختار ملف المعالج المناسب', () {
      expect(wantedAssets('android', '3.9.0 (stable) on "android_arm64"').first, 'mada-android-arm64.apk');
      expect(wantedAssets('android', '3.9.0 (stable) on "android_arm"').first, 'mada-android-arm32.apk');
      expect(wantedAssets('android', 'x').first, 'mada-android.apk');
      expect(wantedAssets('windows', ''), ['mada-windows.zip']);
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

  group('النطق حرفًا بحرف', () {
    test('يجد أقرب كلمة ويلوّن الحروف', () {
      expect(closestHeard('through', 'I went true the door'), 'true');
      final d = letterDiff('three', 'tree');
      expect(d.map((e) => e.$2).toList(), [true, false, true, true, true]);
      expect(letterDiff('cat', null).every((e) => !e.$2), isTrue);
      expect(closestHeard('elephant', 'hi'), isNull);
    });
  });

  group('خطة الآيلتس', () {
    test('خطة حتى يوم الامتحان مع مراجعة خفيفة قبله', () {
      final now = DateTime(2026, 12, 1);
      final p = IeltsPlan(DateTime(2026, 12, 15), 7.0, 5.5);
      final plan = buildIeltsPlan(p, now);
      expect(plan.length, 14);
      expect(plan.last.$2, contains('يوم الامتحان'));
      expect(plan[plan.length - 2].$2, contains('مراجعة خفيفة'));
      expect(buildIeltsPlan(IeltsPlan(DateTime(2026, 11, 1), 7, 6), now), isEmpty);
    });
  });

  group('الشجرة وتحدي الشهر', () {
    test('تكبر الشجرة بالأيام وتذبل بعد الانقطاع', () {
      final s = AppState();
      final now = DateTime(2026, 12, 20);
      expect(treeOf(s, now).stage, 0);
      s.days = [for (var i = 0; i < 8; i++) dayKey(now.subtract(Duration(days: i)))];
      final t = treeOf(s, now);
      expect(t.stage, 3);
      expect(t.wilting, isFalse);
      expect(treeOf(s, now.add(const Duration(days: 5))).wilting, isTrue);
    });

    test('تحدي الشهر يحسب هذا الشهر فقط', () {
      final s = AppState();
      final now = DateTime(2026, 12, 20); // 12 % 4 == 0 → المفردات
      final c = monthChallenge(s, now);
      expect(c.id, 'vocab');
      expect(c.progress, 0);
      expect(c.done, isFalse);
    });
  });

  group('الإصدار 0.19', () {
    test('قياس الطلاقة: كلمات في الدقيقة وكلمات الحشو', () {
      final r = fluencyOf('Well um I think um it is good', 30);
      expect(r.$1, 16);
      expect(r.$3['um'], 2);
      expect(r.$2, greaterThanOrEqualTo(2));
      expect(fluencyOf('hello', 0).$1, 0);
    });

    test('أفضل ساعة للتذكير', () {
      expect(bestHourOf([9, 9]), isNull);
      expect(bestHourOf([9, 21, 21, 21, 8, 21]), 21);
    });

    test('توقّع درجة الآيلتس', () {
      final s = AppState();
      expect(predictBand(s), isNull);
      for (final k in ['listen', 'read', 'write', 'speak']) {
        s.skillLog.add({'k': k, 'v': 72, 'd': '2026-12-01'});
        s.skillLog.add({'k': k, 'v': 74, 'd': '2026-12-02'});
      }
      final p = predictBand(s)!;
      expect(p.$1, 6.5);
      expect(p.$2, 8);
    });

    test('مقارنة الفصل تحدّد أضعف مهارة', () {
      final (avg, weak) = classSkillAverages([
        {'skills': {'read': 80, 'write': 40}},
        {'skills': {'read': 60, 'write': 50}},
        null,
      ]);
      expect(avg['read'], 70);
      expect(avg['write'], 45);
      expect(weak, 'write');
    });
  });

  group('الإصدار 0.20', () {
    test('عدد الكلمات المسموعة (الاختصار كلمة واحدة)', () {
      expect(spokenWordCount("I don't know, really."), 4);
    });

    test('مقارنة الكلام: البداية مقابل الآن', () {
      final d = DateTime(2026, 12, 1);
      final list = [
        SpeechEntry(d, 60, 5, 50, null, 'fluency', ''),
        SpeechEntry(d, 120, 1, 100, null, 'fluency', ''),
      ];
      final c = compareSpeech(list)!;
      expect(c.wpmFrom, 60);
      expect(c.wpmTo, 120);
      expect(c.fillTo < c.fillFrom, isTrue);
      expect(compareSpeech(list.take(1).toList()), isNull);
    });

    test('إخفاء السطور والألقاب', () {
      expect(maskLine('Hello there friend', 0, 1), 'Hello there friend');
      expect(maskLine('Hello there friend', 3, 1), '( … )');
      expect(maskLine('Hello there friend', 2, 1), isNot('Hello there friend'));
      expect(actorTitle(5), contains('ممثل مدى'));
    });

    test('السكريبتات: أدوار صحيحة وحفظ واسترجاع', () {
      for (final s in builtInScripts) {
        expect(s.roles.length, greaterThanOrEqualTo(2), reason: s.id);
        expect(s.roles.contains('_'), isFalse);
      }
      final s = builtInScripts.first;
      final back = Script.fromJson(s.toJson());
      expect(back.lines.length, s.lines.length);
      expect(back.roles, s.roles);
    });
  });

  group('الإصدار 0.21', () {
    test('العوالم: معرّفات فريدة ومواضع صحيحة', () {
      expect(zones.map((z) => z.id).toSet().length, zones.length);
      for (final z in zones) {
        for (final o in z.objects) {
          expect(o.x, inInclusiveRange(0, 1), reason: '${z.id}/${o.en}');
          expect(o.y, inInclusiveRange(0, 1), reason: '${z.id}/${o.en}');
        }
      }
    });

    test('المدينة تكبر والصعوبة تتكيّف', () {
      expect(cityVisible(0, 12), 5);
      expect(cityVisible(10000, 12), 12);
      expect(nextDifficulty(1, true, 2), 2);
      expect(nextDifficulty(4, true, 2), 4);
      expect(nextDifficulty(1, false, 0), 1);
      expect(nextDifficulty(3, false, 0), 2);
    });

    test('العالم المصنوع يُحفظ ويُسترجع', () {
      final z = WorldStore.fromJson({'title': 'Market', 'title_ar': 'السوق', 'sky': ['DDEEFF', 'FFE3F1'], 'objects': [
        {'emoji': '🍎', 'en': 'apple', 'ar': 'تفاحة', 'x': 1.5, 'y': -1},
        {'emoji': '🚰', 'en': 'tap', 'ar': 'صنبور', 'x': 0.4, 'y': 0.5, 'on': 'The tap is running.', 'off': 'The tap is off.'},
      ]});
      expect(z.objects.first.x, 0.95);
      expect(z.objects.first.y, 0.1);
      expect(z.objects.last.hasState, isTrue);
      final back = WorldStore.fromJson(WorldStore.toJson(z));
      expect(back.objects.length, 2);
      expect(back.title, 'السوق');
    });

    test('مسار الاتجاهات يبقى داخل الخريطة', () {
      final r = math.Random(3);
      for (var i = 0; i < 50; i++) {
        final (dest, steps) = makeRoute(r, size: 5, turns: 1 + i % 3);
        expect(dest.$1, inInclusiveRange(0, 4));
        expect(dest.$2, inInclusiveRange(0, 4));
        expect(steps, isNotEmpty);
      }
    });

    test('المحاكاة والصداقة والخطة', () {
      expect(applyEffects({'a': 50, 'b': 95}, {'a': -70, 'b': 20}), {'a': 0, 'b': 100});
      expect(friendship(0).$1, 0);
      expect(friendship(35).$1, 3);
      expect(friendship(999).$1, 5);
      expect(weeksToNext('b1', 20, 5, 0), closeTo(120, 0.01));
      expect(weeksToNext('b1', 0, 5, 0), double.infinity);
      expect(readiness(AppState()).$1, 0);
    });

    test('خريطة المهارات بلا حلقات', () {
      final d = SkillMapScreen.depths();
      expect(d['letters'], 0);
      expect(d['essay']!, greaterThan(d['paragraph']!));
    });
  });

  group('الإصدار 0.22', () {
    test('رسائل التذكير واضحة', () {
      expect(reminderMessage(null), isNull);
      expect(reminderMessage('denied'), contains('الإشعارات'));
      expect(reminderMessage('unsupported'), contains('الهاتف'));
      expect(reminderMessage('error:x'), isNot(contains('setup.ps1')));
    });

    test('بيانات ألعاب الأطفال سليمة', () {
      expect(riddles.length, greaterThanOrEqualTo(30));
      expect(riddles.map((r) => r.$2).toSet().length, riddles.length, reason: 'لكل لغز إجابة مختلفة');
      expect(opposites.length, greaterThanOrEqualTo(10));
      expect(animalSounds.length, greaterThanOrEqualTo(4));
      expect(stickerPool.toSet().length, stickerPool.length);
      expect(allKidWords.length, greaterThan(40));
    });
  });

  group('الإصدار 0.23: رحلتي', () {
    test('المنهج كامل: ٨ وحدات لكل مستوى', () {
      for (final l in levelOrder) {
        expect(journeyUnits[l]?.length, 8, reason: l);
      }
    });

    test('الخطوة التالية والفتح بالترتيب', () {
      final p = <String, int>{};
      expect(nextStep(p, 'a1'), (0, 0));
      expect(unitOpen(p, 'a1', 1), isFalse);
      for (final s in journeySteps) {
        p[stepKey('a1', 0, s.$1)] = 80;
      }
      expect(unitDone(p, 'a1', 0), isTrue);
      expect(unitOpen(p, 'a1', 1), isTrue);
      expect(nextStep(p, 'a1'), (1, 0));
      p[stepKey('a1', 1, 'vocab')] = 0;
      expect(stepOpen(p, 'a1', 1, 1), isTrue);
      expect(stepOpen(p, 'a1', 1, 2), isFalse);
    });

    test('الرسوب في الاختبار لا يفتح الوحدة التالية', () {
      final p = {for (final s in journeySteps) stepKey('b1', 0, s.$1): 50};
      expect(unitDone(p, 'b1', 0), isFalse);
      expect(nextStep(p, 'b1'), (0, journeySteps.length - 1));
    });

    test('التقدّم والوقت المتبقي وخطة اليوم', () {
      final p = <String, int>{};
      expect(levelProgress(p, 'a2'), 0);
      final total = remainingMinutes(p, 'a2');
      expect(total, greaterThan(300));
      expect(weeksLeft(p, 'a2', 30, 5), closeTo(total / 150, 0.001));
      final plan = dailyPlan(p, 'a2', 30, dueWords: 12, weakAr: 'الاستماع');
      expect(plan.first.kind, 'review');
      expect(plan.where((x) => x.kind == 'step'), isNotEmpty);
      expect(plan.fold<int>(0, (a, b) => a + b.minutes), lessThanOrEqualTo(40));
      expect(nextLevel('a2'), 'b1');
      expect(nextLevel('c2'), isNull);
    });
  });

  test('قراءة الإجابة الصحيحة بأي شكل', () {
    const opts = ['صوت', 'حرف', 'كلمة'];
    expect(answerIndex({'answer': 1, 'options': opts}), 1);
    expect(answerIndex({'answer': '2', 'options': opts}), 2);
    expect(answerIndex({'answer': 'B', 'options': opts}), 1);
    expect(answerIndex({'answer': 'حرف', 'options': opts}), 1);
    expect(answerIndex({'answer': null, 'options': opts}), isNull);
  });

  group('الإصدار 0.24: المحرّك ثلاثي الأبعاد', () {
    test('الدوران يحفظ الطول', () {
      const v = V3(1, 2, 3);
      expect(v.rotY(1.2).length, closeTo(v.length, 1e-9));
      expect(v.rotX(0.7).rotZ(2).length, closeTo(v.length, 1e-9));
      expect(const V3(1, 0, 0).cross(const V3(0, 1, 0)).z, 1);
    });

    test('الأشكال الأساسية والدمج', () {
      final b = box(1, 1, 1, const Color(0xFF000000));
      expect(b.v.length, 8);
      expect(b.t.length, 12);
      final m = Mesh.merge([b, b]);
      expect(m.v.length, 16);
      expect(m.t.last.a, greaterThanOrEqualTo(8));
      final s = sphere(1, const Color(0xFF000000), seg: 8, rings: 6);
      for (final p in s.v) {
        expect(p.length, closeTo(1, 1e-9));
      }
    });

    test('المشاهد تحتوي أجزاء بأسماء', () {
      expect(roomScene().parts.where((p) => p.en.isNotEmpty).length, greaterThanOrEqualTo(8));
      expect(zooScene().parts.where((p) => p.en.isNotEmpty).length, zooAnimals.length);
      expect(spaceScene().parts.any((p) => p.id == 'earth'), isTrue);
      expect(bodyScene().parts.any((p) => p.id == 'eyes'), isTrue);
      for (final a in zooAnimals) {
        expect(animalMesh(a.$1).t, isNotEmpty, reason: a.$1);
      }
      final arm = humanParts(looks['suhail']!).firstWhere((p) => p.id == 'armR');
      expect(arm.meshAt!(1.0).v.length, arm.mesh.v.length);
    });
  });
}
