import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'cloud.dart';
import 'journey.dart';
import 'journey_data.dart';
import 'motivation.dart';
import 'screens/kids_play.dart' show riddles;
import 'state.dart';
import 'word_of_day.dart';

// =====================================================================
// 📱 ويدجيت Mada الشامل على الشاشة الرئيسية (أندرويد): بيانات بالإنجليزية
// =====================================================================

const _treeEn = ['Seed', 'Sprout', 'Seedling', 'Sapling', 'Tree', 'Blossom tree', 'Fruit tree'];

/// لغز اليوم للويدجيت: (السؤال القصير، الخياران، رقم الصحيح)
(String, String, String, int) widgetRiddle(DateTime d) {
  final n = DateTime(d.year, d.month, d.day).difference(DateTime(2024)).inDays;
  final r = riddles[n % riddles.length];
  final other = riddles[(n * 7 + 3) % riddles.length];
  final wrong = other.$2 == r.$2 ? riddles[(n + 1) % riddles.length].$2 : other.$2;
  final first = n.isEven;
  // جملة قصيرة تناسب خانة صغيرة: آخر جزء من اللغز
  final parts = r.$1.split(RegExp(r'(?<=\.)\s+'));
  var q = parts.length > 1 ? parts.last : r.$1;
  if (q.length > 26) q = '${q.substring(0, 24)}…';
  return ('❓ $q', first ? r.$2 : wrong, first ? wrong : r.$2, first ? 0 : 1);
}

/// جملة سُهيل حسب الوقت
String suhailLine(String name, int hour) {
  final n = name.isEmpty ? '' : ', $name';
  if (hour >= 5 && hour < 12) return 'Good morning$n! Ready for a new word?';
  if (hour >= 12 && hour < 17) return 'Hi$n! Five minutes of English now?';
  if (hour >= 17 && hour < 21) return 'Good evening$n! Let\'s finish today\'s step.';
  return 'Before bed$n: review 5 words with me?';
}

Future<void> pushMadaWidget(AppState s) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final now = DateTime.now();
    final day = '${now.year}-${now.month}-${now.day}';
    // كلمات الأيام السبعة القادمة (Next يقلّب بينها)
    final words = [
      for (var k = 0; k < 7; k++)
        () {
          final (w, _, ex) = wordOfDay(s, now.add(Duration(days: k)));
          return {'w': w, 'ex': ex};
        }(),
    ];
    final lastDay = await HomeWidget.getWidgetData<String>('mw_day');
    if (lastDay != day) {
      await HomeWidget.saveWidgetData<int>('mw_idx', 0);
      await HomeWidget.saveWidgetData<String>('mw_riddle_state', '');
      await HomeWidget.saveWidgetData<String>('mw_day', day);
    }
    await HomeWidget.saveWidgetData<String>('mw_words', jsonEncode(words));
    await HomeWidget.saveWidgetData<String>('mw_word', words.first['w']);
    await HomeWidget.saveWidgetData<String>('mw_ex', words.first['ex']);

    final st = s.streak;
    await HomeWidget.saveWidgetData<String>('mw_streak_v', '$st ${st == 1 ? 'day' : 'days'}');
    await HomeWidget.saveWidgetData<String>('mw_streak_s', st == 0 || s.days.contains(dayKey(now)) ? 'Streak' : '5 min today!');

    final lv = s.profile?.level ?? 'a1';
    final nx = nextStep(s.journey, lv);
    await HomeWidget.saveWidgetData<String>('mw_journey_v', '${(levelProgress(s.journey, lv) * 100).round()}%');
    final lvName = lv == 'pa1' ? 'Pre-A1' : lv.toUpperCase();
    await HomeWidget.saveWidgetData<String>('mw_journey_s', nx == null ? '$lvName · Exam' : '$lvName · U${nx.$1 + 1}');

    final tr = treeOf(s, now);
    await HomeWidget.saveWidgetData<String>('mw_tree_v', _treeEn[tr.stage]);
    await HomeWidget.saveWidgetData<String>('mw_tree_s', tr.toNext > 0 ? '${tr.toNext}d to grow' : 'Grown!');

    var leagueV = '${s.weekXp} XP', leagueS = 'This week';
    if (Cloud.signedIn) {
      try {
        final l = await Cloud.league().timeout(const Duration(seconds: 5));
        final i = l.indexWhere((m) => m['user_id'] == Cloud.uid || m['id'] == Cloud.uid || m['me'] == true);
        if (i >= 0) {
          leagueV = '#${i + 1}';
          leagueS = 'League ▲';
        }
      } catch (_) {}
    }
    await HomeWidget.saveWidgetData<String>('mw_league_v', leagueV);
    await HomeWidget.saveWidgetData<String>('mw_league_s', leagueS);

    await HomeWidget.saveWidgetData<String>('mw_suhail', suhailLine(s.profile?.name ?? '', now.hour));

    final (q, o0, o1, ans) = widgetRiddle(now);
    await HomeWidget.saveWidgetData<String>('mw_riddle_q', q);
    await HomeWidget.saveWidgetData<String>('mw_opt0', o0);
    await HomeWidget.saveWidgetData<String>('mw_opt1', o1);
    await HomeWidget.saveWidgetData<int>('mw_answer', ans);

    await HomeWidget.updateWidget(androidName: 'WordWidgetProvider');
  } catch (_) {}
}

/// كلمة الويدجيت الظاهرة الآن (لزر 🔊)
Future<String?> widgetCurrentWord() async {
  try {
    final list = jsonDecode(await HomeWidget.getWidgetData<String>('mw_words') ?? '[]') as List;
    final i = await HomeWidget.getWidgetData<int>('mw_idx') ?? 0;
    if (list.isEmpty) return null;
    return '${(list[i % list.length] as Map)['w']}';
  } catch (_) {
    return null;
  }
}

/// للاختبارات: كم وحدة في المستوى
int unitsIn(String lv) => journeyUnits[lv]?.length ?? 0;
