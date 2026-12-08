import 'dart:async';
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
  return (q, first ? r.$2 : wrong, first ? wrong : r.$2, first ? 0 : 1);
}

/// جملة سُهيل حسب الوقت
String suhailLine(String name, int hour) {
  final n = name.isEmpty ? '' : ', $name';
  if (hour >= 5 && hour < 12) return 'Good morning$n! Ready for a new word?';
  if (hour >= 12 && hour < 17) return 'Hi$n! Five minutes of English now?';
  if (hour >= 17 && hour < 21) return 'Good evening$n! Let\'s finish today\'s step.';
  return 'Before bed$n: review 5 words with me?';
}

// ترتيب الدوري محفوظ في الذاكرة، ويُجلب في الخلفية مرة كل ٣٠ دقيقة على الأكثر
String? _rank;
DateTime? _rankAt;
bool _rankBusy = false;
// آخر بيانات أُرسلت للويدجيت: لا نعيد رسمه إن لم يتغيّر شيء (إعادة الرسم تُخفيه لحظة)
String? _lastSig;
Timer? _pending;

/// عند الرجوع للتطبيق: نلغي أي تحديث مؤجّل للويدجيت
void cancelPendingWidget() {
  _pending?.cancel();
  _pending = null;
}

/// [delay]: عند الخروج من التطبيق نؤجّل إعادة الرسم حتى تظهر الشاشة الرئيسية،
/// فيتحدّث الويدجيت في مكانه بدل أن يُعاد بناؤه (ويختفي لحظة) عند رجوعها.
Future<void> pushMadaWidget(AppState s, {Duration delay = Duration.zero}) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final now = DateTime.now();
    final day = '${now.year}-${now.month}-${now.day}';
    final words = [
      for (var k = 0; k < 7; k++)
        () {
          final (w, _, ex) = wordOfDay(s, now.add(Duration(days: k)));
          return {'w': w, 'ex': ex};
        }(),
    ];
    final st = s.streak;
    final lv = s.profile?.level ?? 'a1';
    final nx = nextStep(s.journey, lv);
    final lvName = lv == 'pa1' ? 'Pre-A1' : lv.toUpperCase();
    final tr = treeOf(s, now);
    final (q, o0, o1, ans) = widgetRiddle(now);
    final data = <String, String>{
      'mw_words': jsonEncode(words),
      'mw_word': '${words.first['w']}',
      'mw_ex': '${words.first['ex']}',
      'mw_streak_v': '$st ${st == 1 ? 'day' : 'days'}',
      'mw_streak_s': st == 0 || s.days.contains(dayKey(now)) ? 'Streak' : '5 min today!',
      'mw_journey_v': '${(levelProgress(s.journey, lv) * 100).round()}%',
      'mw_journey_s': nx == null ? '$lvName · Exam' : '$lvName · U${nx.$1 + 1}',
      'mw_tree_v': _treeEn[tr.stage],
      'mw_tree_s': tr.toNext > 0 ? '${tr.toNext}d to grow' : 'Grown!',
      'mw_league_v': _rank ?? '${s.weekXp} XP',
      'mw_league_s': _rank != null ? 'League' : 'This week',
      'mw_suhail': suhailLine(s.profile?.name ?? '', now.hour),
      'mw_riddle_q': q,
      'mw_opt0': o0,
      'mw_opt1': o1,
    };
    final sig = '$day|$ans|${jsonEncode(data)}';
    if (sig != _lastSig) {
      if (_lastSig == null || !_lastSig!.startsWith('$day|')) {
        final lastDay = await HomeWidget.getWidgetData<String>('mw_day');
        if (lastDay != day) {
          await HomeWidget.saveWidgetData<int>('mw_idx', 0);
          await HomeWidget.saveWidgetData<String>('mw_riddle_state', '');
          await HomeWidget.saveWidgetData<String>('mw_day', day);
        }
      }
      await Future.wait([
        for (final e in data.entries) HomeWidget.saveWidgetData<String>(e.key, e.value),
        HomeWidget.saveWidgetData<int>('mw_answer', ans),
      ]);
      cancelPendingWidget();
      if (delay == Duration.zero) {
        await HomeWidget.updateWidget(androidName: 'WordWidgetProvider');
        _lastSig = sig;
      } else {
        _pending = Timer(delay, () {
          _pending = null;
          HomeWidget.updateWidget(androidName: 'WordWidgetProvider').then((_) => _lastSig = sig).catchError((_) {});
        });
      }
    }
    _refreshRank(s);
  } catch (_) {}
}

/// يجلب ترتيب الدوري في الخلفية دون أن يؤخّر الويدجيت، ويحدّثه فقط إن تغيّر
void _refreshRank(AppState s) {
  if (!Cloud.signedIn || _rankBusy) return;
  if (_rankAt != null && DateTime.now().difference(_rankAt!) < const Duration(minutes: 30)) return;
  _rankBusy = true;
  Cloud.league().timeout(const Duration(seconds: 8)).then((l) {
    _rankAt = DateTime.now();
    final i = l.indexWhere((m) => m['user_id'] == Cloud.uid || m['id'] == Cloud.uid || m['me'] == true);
    final r = i >= 0 ? '#${i + 1}' : null;
    if (r != _rank) {
      _rank = r;
      pushMadaWidget(s);
    }
  }).catchError((_) {}).whenComplete(() => _rankBusy = false);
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
