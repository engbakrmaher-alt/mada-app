import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import 'state.dart';

// =====================================================================
// 🌟 كلمة اليوم: من كلماتك الصعبة أولًا، وإلا من قائمة كلمات مفيدة.
// تظهر في الصفحة الرئيسية، وفي ويدجت على شاشة الهاتف (أندرويد).
// =====================================================================

const _builtIn = <(String, String, String)>[
  ('journey', 'رحلة', 'Learning English is a long journey.'),
  ('improve', 'يحسّن', 'I want to improve my speaking.'),
  ('confident', 'واثق', 'She feels confident at work.'),
  ('opportunity', 'فرصة', 'This job is a great opportunity.'),
  ('achieve', 'يحقّق', 'You can achieve your goals.'),
  ('curious', 'فضولي', 'Children are naturally curious.'),
  ('schedule', 'جدول مواعيد', 'My schedule is busy today.'),
  ('patient', 'صبور', 'Be patient with yourself.'),
  ('borrow', 'يستعير', 'Can I borrow your pen?'),
  ('suggest', 'يقترح', 'I suggest we start early.'),
  ('reliable', 'موثوق', 'He is a reliable friend.'),
  ('deadline', 'موعد نهائي', 'The deadline is on Friday.'),
  ('afford', 'يستطيع تحمّل التكلفة', "I can't afford a new car."),
  ('recommend', 'يوصي بـ', 'Can you recommend a good book?'),
  ('habit', 'عادة', 'Reading every day is a good habit.'),
  ('challenge', 'تحدٍّ', 'Every challenge makes you stronger.'),
  ('fluent', 'طليق', 'She is fluent in three languages.'),
  ('appointment', 'موعد', 'I have a doctor’s appointment.'),
  ('advice', 'نصيحة', 'Thanks for your advice.'),
  ('effort', 'جهد', 'Success needs effort.'),
  ('neighbour', 'جار', 'My neighbour is very kind.'),
  ('reduce', 'يقلّل', 'We should reduce waste.'),
  ('purpose', 'هدف', 'What is the purpose of this meeting?'),
  ('generous', 'كريم', 'It was generous of you to help.'),
  ('practise', 'يتدرّب', 'Practise a little every day.'),
  ('explore', 'يستكشف', "Let's explore the old city."),
  ('remind', 'يذكّر', 'Please remind me tomorrow.'),
  ('worth', 'يستحق', 'This film is worth watching.'),
  ('manage', 'يتدبّر', 'I managed to finish on time.'),
  ('grateful', 'ممتن', 'I am grateful for your help.'),
];

/// (الكلمة، المعنى، مثال) لهذا اليوم
(String, String, String) wordOfDay(AppState s, [DateTime? now]) {
  final d = now ?? DateTime.now();
  final n = DateTime(d.year, d.month, d.day).difference(DateTime(2024)).inDays;
  final hard = s.hardWords;
  final pool = hard.isNotEmpty ? hard : s.words;
  if (pool.length >= 5) {
    final w = pool[n % pool.length];
    return (w.word, w.ar, w.example);
  }
  return _builtIn[n % _builtIn.length];
}

/// يحدّث ويدجت الشاشة الرئيسية (أندرويد فقط)
Future<void> pushWordWidget(AppState s) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final (w, ar, ex) = wordOfDay(s);
    await HomeWidget.saveWidgetData<String>('word', w);
    await HomeWidget.saveWidgetData<String>('ar', ar);
    await HomeWidget.saveWidgetData<String>('ex', ex);
    await HomeWidget.updateWidget(androidName: 'WordWidgetProvider');
  } catch (_) {}
}
