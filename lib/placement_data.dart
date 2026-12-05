/// أسئلة اختبار تحديد المستوى من A1 إلى C2 (ستة أسئلة لكل مستوى). تقدر تضيف أو تغيّر أسئلة هنا.
/// answer = رقم الإجابة الصح (بيبدأ من 0)
class PQ {
  final String q;
  final List<String> options;
  final int answer;
  final String level;
  const PQ(this.q, this.options, this.answer, this.level);
}

const placementQuestions = [
  // A1
  PQ('I ___ a student.', ['is', 'are', 'am', 'be'], 2, 'a1'),
  PQ('Where ___ your keys?', ['is', 'are', 'am', 'be'], 1, 'a1'),
  PQ('My name ___ Sara.', ['am', 'is', 'are', 'be'], 1, 'a1'),
  PQ('___ you like coffee?', ['Does', 'Is', 'Do', 'Are'], 2, 'a1'),
  PQ('This is ___ apple.', ['a', 'an', 'the a', 'two'], 1, 'a1'),
  PQ('They ___ from Egypt.', ['is', 'am', 'be', 'are'], 3, 'a1'),
  // A2
  PQ('He is ___ than his brother.', ['tall', 'taller', 'tallest', 'more tall'], 1, 'a2'),
  PQ('I ___ TV when you called.', ['watched', 'was watching', 'am watching', 'watch'], 1, 'a2'),
  PQ('She ___ to work every day.', ['go', 'goes', 'going', 'gone'], 1, 'a2'),
  PQ('I have lived here ___ 2019.', ['for', 'since', 'from', 'at'], 1, 'a2'),
  PQ("There aren't ___ eggs in the fridge.", ['some', 'any', 'much', 'a'], 1, 'a2'),
  PQ('Yesterday we ___ a great film.', ['see', 'seen', 'saw', 'have see'], 2, 'a2'),
  // B1
  PQ('You ___ wear a seatbelt; it is the law.', ['must', 'might', 'could', 'would'], 0, 'b1'),
  PQ('She asked me where I ___.', ['live', 'lived', 'am living', 'do live'], 1, 'b1'),
  PQ('If it rains tomorrow, we ___ at home.', ['stay', 'will stay', 'would stay', 'stayed'], 1, 'b1'),
  PQ('The report ___ by the manager last week.', ['wrote', 'was written', 'has written', 'is writing'], 1, 'b1'),
  PQ("I'm not used to ___ so early.", ['wake up', 'waking up', 'woke up', 'be wake'], 1, 'b1'),
  PQ('Could you tell me where ___?', ['is the station', 'the station is', 'does the station', 'the station does'], 1, 'b1'),
  // B2
  PQ('If I ___ about the traffic, I would have left earlier.', ['knew', 'had known', 'have known', 'would know'], 1, 'b2'),
  PQ('He is believed ___ the country last year.', ['to leave', 'to have left', 'leaving', 'left'], 1, 'b2'),
  PQ('By the time we arrived, the meeting ___.',
      ['already started', 'has already started', 'had already started', 'was already start'], 2, 'b2'),
  PQ('I wish I ___ more time to finish the project.', ['have', 'had', 'will have', 'would had'], 1, 'b2'),
  PQ('Hardly ___ the office when the phone rang.', ['I had left', 'had I left', 'I left', 'did I leave'], 1, 'b2'),
  PQ('The new rules will ___ next month.', ['come into effect', 'come in force', 'make effect', 'bring effect'], 0, 'b2'),
  // C1
  PQ('Little ___ that the plan had already failed.', ['they knew', 'did they know', 'knew they', 'they did know'], 1, 'c1'),
  PQ('The findings ___ doubt on the original theory.', ['cast', 'threw', 'put', 'made'], 0, 'c1'),
  PQ('Not until the results came out ___ how serious the problem was.',
      ['we realised', 'did we realise', 'we did realise', 'had realised'], 1, 'c1'),
  PQ('The proposal was rejected, ___ we had expected.', ['as', 'which', 'what', 'that'], 0, 'c1'),
  PQ('Which is the most formal? "We need to ___ the issue before the deadline."',
      ['sort out', 'deal with', 'address', 'fix up'], 2, 'c1'),
  PQ('Her argument was so ___ that nobody could disagree.', ['compelling', 'compelled', 'compulsive', 'complying'], 0, 'c1'),
  // C2
  PQ('The minister\'s speech was full of ___ promises that nobody believed.', ['hollow', 'empty-handed', 'void', 'vacant'], 0, 'c2'),
  PQ('So ___ was the storm that the ferry was cancelled.', ['severe', 'severely', 'severity', 'more severe'], 0, 'c2'),
  PQ('Had the board ___ the risks, the merger would never have gone ahead.',
      ['appreciated', 'been appreciating', 'appreciate', 'to appreciate'], 0, 'c2'),
  PQ('His remarks were ___ to provoke a reaction; he knew exactly what he was doing.',
      ['calculated', 'calculating', 'counted', 'reckoned'], 0, 'c2'),
  PQ('Which word best completes it? "The evidence, ___ compelling, is not conclusive."',
      ['albeit', 'despite', 'whereas', 'notwithstanding that'], 0, 'c2'),
  PQ('She has a ___ for saying the wrong thing at the worst possible moment.',
      ['knack', 'flair', 'gift of', 'talent in'], 0, 'c2'),
];

/// يحدّد المستوى من A1 إلى C2: المستوى «يُجتاز» بثلاث إجابات صحيحة من أربع،
/// والنتيجة أعلى مستوى مُجتاز، ونتوقف بعد مستويين متتاليين غير مُجتازين.
String levelFromAnswers(Map<String, int> correctByLevel) {
  const order = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
  String? best;
  var misses = 0;
  for (final lv in order) {
    if ((correctByLevel[lv] ?? 0) >= 3) {
      best = lv;
      misses = 0;
    } else if (++misses >= 2) {
      break;
    }
  }
  if (best != null) return best;
  return (correctByLevel['a1'] ?? 0) >= 2 ? 'a1' : 'pa1';
}

String levelFromScore(int correct) {
  if (correct >= 13) return 'c1';
  if (correct >= 9) return 'b2';
  if (correct >= 5) return 'b1';
  if (correct >= 3) return 'a2';
  return 'a1';
}

const levelAr = {
  'pa1': 'تمهيدي (Pre-A1)',
  'a1': 'مبتدئ (A1)',
  'a2': 'أساسي (A2)',
  'b1': 'متوسط (B1)',
  'b2': 'فوق المتوسط (B2)',
  'c1': 'متقدم (C1)',
  'c2': 'متمكّن (C2)',
};

/// ترتيب المستويات وفق الإطار الأوروبي المرجعي (CEFR)
const levelOrder = ['pa1', 'a1', 'a2', 'b1', 'b2', 'c1', 'c2'];

const levelDescAr = {
  'pa1': 'بداية الطريق: الحروف والكلمات الأساسية والتحيات. سنبدأ معك من الصفر بهدوء.',
  'a1': 'تعرف كلمات وجملًا بسيطة. سنبني التعارف والجمل الأساسية والمواقف اليومية.',
  'c2': 'تستخدم اللغة بإتقان قريب من أهلها. سنركّز على الدقة البلاغية والأسلوب الرفيع.',
  'a2': 'تفهم الجمل البسيطة وتستطيع التحدث في المواقف اليومية السهلة. سنبني أساسك خطوة بخطوة.',
  'b1': 'تتعامل مع أغلب المواقف، لكن لديك بعض الأخطاء في الأزمنة والتراكيب. سنعزّز ثقتك وطلاقتك.',
  'b2': 'مستواك جيد وتستطيع العمل بالإنجليزية. سنركّز على الدقة والمفردات الأقوى.',
  'c1': 'مستواك متقدّم. سنصقل أسلوبك ونعدّك لأعلى درجات الآيلتس.',
};


/// 🎯 اختبار تكيّفي: يبدأ من مستوى متوقَّع، فإن أجبت صوابًا صعد مستوى، وإن أخطأت نزل.
/// ينتهي بعد ١٢ سؤالًا على الأكثر (أو أبكر حين يتّضح المستوى)، فيأخذ نصف وقت الاختبار الكامل.
class AdaptivePlacement {
  static const levels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
  static const maxQuestions = 12;
  final List<PQ> pool;
  int rung;
  final asked = <String, int>{};
  final correct = <String, int>{};
  final _used = <PQ>{};
  final _trail = <int>[];
  int count = 0;
  PQ? current;

  AdaptivePlacement({String start = 'b1', List<PQ>? questions})
      : pool = questions ?? placementQuestions,
        rung = levels.indexOf(start).clamp(0, 5) {
    current = _pick();
  }

  PQ? _pick() {
    // سؤال لم يُسأل من المستوى الحالي، وإلا من أقرب مستوى
    for (final d in const [0, -1, 1, -2, 2]) {
      final r = rung + d;
      if (r < 0 || r > 5) continue;
      for (final q in pool) {
        if (q.level == levels[r] && !_used.contains(q)) return q;
      }
    }
    return null;
  }

  bool get done => current == null;
  int get total => maxQuestions;

  void answer(int k) {
    final q = current;
    if (q == null) return;
    _used.add(q);
    count++;
    final ok = k == q.answer;
    asked[q.level] = (asked[q.level] ?? 0) + 1;
    if (ok) correct[q.level] = (correct[q.level] ?? 0) + 1;
    _trail.add(levels.indexOf(q.level));
    rung = (levels.indexOf(q.level) + (ok ? 1 : -1)).clamp(0, 5);
    current = _finished ? null : _pick();
  }

  bool get _finished {
    if (count >= maxQuestions) return true;
    final c2 = correct['c2'] ?? 0, a1Wrong = (asked['a1'] ?? 0) - (correct['a1'] ?? 0);
    if (c2 >= 3) return true; // أتقن الأعلى
    if (a1Wrong >= 3) return true; // البداية من الصفر
    // استقرّ بين مستويين متجاورين في آخر ستة أسئلة
    if (count >= 8) {
      final last = _trail.sublist(_trail.length - 6).toSet();
      if (last.length <= 2 && (last.length < 2 || (last.first - last.last).abs() == 1)) return true;
    }
    return false;
  }

  int get correctTotal => correct.values.fold(0, (a, b) => a + b);

  /// المستوى: أعلى مستوى أجبت فيه ٦٠٪ فأكثر من سؤالين على الأقل
  String get result {
    String? best;
    for (final lv in levels) {
      final a = asked[lv] ?? 0, c = correct[lv] ?? 0;
      if (a >= 2 && c / a >= 0.6) best = lv;
      if (a == 1 && c == 1 && lv == 'c2' && (correct['c1'] ?? 0) >= 2) best = lv;
    }
    if (best != null) return best;
    return (correct['a1'] ?? 0) >= 1 ? 'a1' : 'pa1';
  }
}
