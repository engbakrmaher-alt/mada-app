import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'voice.dart';

String dayKey([DateTime? d]) {
  final x = d ?? DateTime.now();
  return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
}

String weekKey([DateTime? d]) {
  final x = d ?? DateTime.now();
  final day = DateTime.utc(x.year, x.month, x.day);
  final thursday = day.add(Duration(days: 4 - day.weekday));
  final jan1 = DateTime.utc(thursday.year, 1, 1);
  final w = thursday.difference(jan1).inDays ~/ 7 + 1;
  return '${thursday.year}-W$w';
}

/// يحوّل الأرقام العربية والفارسية إلى أرقام لاتينية (لرمز وليّ الأمر)
String latinDigits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩', fa = '۰۱۲۳۴۵۶۷۸۹';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = ar.indexOf(ch), j = fa.indexOf(ch);
    b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : ch));
  }
  return b.toString();
}

class Profile {
  String level; // a2 b1 b2 c1
  String goal; // work ielts daily travel
  String field; // مجال الشغل
  String dialect; // eg msa
  String name; // اسم المستخدم
  String photo; // الصورة الشخصية (base64)
  String explain; // أسلوب الشرح: simple | detailed | examples
  String vocab; // مستوى المفردات في الردود: easier | level | harder
  bool kid; // وضع الصغار: محتوى آمن ومبسّط
  Profile({
    this.kid = false,
    this.level = 'b1',
    this.goal = 'work',
    this.field = '',
    this.dialect = 'msa',
    this.name = '',
    this.photo = '',
    this.explain = 'simple',
    this.vocab = 'level',
  });

  Map<String, dynamic> toJson() => {
        'level': level,
        'goal': goal,
        'field': field,
        'dialect': dialect,
        'name': name,
        'photo': photo,
        'explain': explain,
        'vocab': vocab,
        'kid': kid,
      };
  factory Profile.fromJson(Map m) => Profile(
        level: '${m['level'] ?? 'b1'}',
        goal: '${m['goal'] ?? 'work'}',
        field: '${m['field'] ?? ''}',
        dialect: '${m['dialect'] ?? 'msa'}',
        name: '${m['name'] ?? ''}',
        photo: '${m['photo'] ?? ''}',
        explain: '${m['explain'] ?? 'simple'}',
        vocab: '${m['vocab'] ?? 'level'}',
        kid: m['kid'] == true,
      );
  Profile copy() => Profile.fromJson(toJson());
}

class Word {
  final String word, ar, tip, example, exampleAr, date;
  final List<String> tags; // وسوم يختارها المتعلّم: عمل، سفر، صعبة…
  const Word({
    required this.word,
    required this.ar,
    this.tip = '',
    this.example = '',
    this.exampleAr = '',
    this.date = '',
    this.tags = const [],
  });

  Word withTags(List<String> t) =>
      Word(word: word, ar: ar, tip: tip, example: example, exampleAr: exampleAr, date: date, tags: t);

  factory Word.fromAi(Map m) => Word(
        word: '${m['word'] ?? ''}'.trim(),
        ar: '${m['ar'] ?? ''}',
        tip: '${m['tip'] ?? ''}',
        example: '${m['example'] ?? ''}',
        exampleAr: '${m['example_ar'] ?? ''}',
        date: dayKey(),
      );
  factory Word.fromJson(Map m) => Word(
        word: '${m['word'] ?? ''}',
        ar: '${m['ar'] ?? ''}',
        tip: '${m['tip'] ?? ''}',
        example: '${m['example'] ?? ''}',
        exampleAr: '${m['exampleAr'] ?? ''}',
        date: '${m['date'] ?? ''}',
        tags: ((m['tags'] as List?) ?? []).map((e) => '$e').toList(),
      );
  Map<String, dynamic> toJson() => {
        'word': word,
        'ar': ar,
        'tip': tip,
        'example': example,
        'exampleAr': exampleAr,
        'date': date,
        if (tags.isNotEmpty) 'tags': tags,
      };
}

class AppSettings {
  String provider; // claude | gemini
  String claudeKey, geminiKey;
  String claudeModel, claudeQuickModel, geminiModel, geminiQuickModel;
  double textScale;
  String themeMode; // system | light | dark
  double voiceSpeed; // سرعة النطق (1.0 = عادي)
  String accent; // en-US | en-GB
  bool autoSpeak; // نطق ردود المحادثة تلقائيًا
  bool showTranslation; // إظهار الترجمة العربية تحت الجمل
  int sessionMinutes; // مدة الجلسة اليومية: 5 | 10 | 20 | 30
  int restDays; // أيام الراحة المسموحة في الأسبوع دون أن تنقطع السلسلة (0–2)
  bool reminder; // تذكير يومي
  int reminderHour, reminderMinute; // وقت التذكير
  String reminderKind; // نوع النشاط المفضّل في التذكير: any | words | speak | listen | film
  String uiLang; // لغة الواجهة: ar | en
  String parentPin; // رمز وليّ الأمر (لوضع الصغار)
  bool dataSaver; // توفير البيانات: نموذج خفيف وردود أقصر
  int aiDailyLimit; // حدّ يومي لطلبات الذكاء الاصطناعي (0 = بلا حدّ)
  bool highContrast; // تباين عالٍ وخط أعرض
  bool animArt; // حركة صور الأقسام
  AppSettings({
    this.animArt = true,
    this.dataSaver = false,
    this.aiDailyLimit = 0,
    this.highContrast = false,
    this.uiLang = 'ar',
    this.parentPin = '',
    this.reminder = false,
    this.reminderHour = 20,
    this.reminderMinute = 0,
    this.reminderKind = 'any',
    this.sessionMinutes = 10,
    this.restDays = 1,
    this.voiceSpeed = 1.0,
    this.accent = 'en-US',
    this.autoSpeak = true,
    this.showTranslation = true,
    this.provider = 'claude',
    this.claudeKey = '',
    this.geminiKey = '',
    this.claudeModel = 'claude-sonnet-5-5',
    this.claudeQuickModel = 'claude-haiku-5-5',
    this.geminiModel = 'gemini-3.6-flash',
    this.geminiQuickModel = 'gemini-3.5-flash-lite',
    this.textScale = 1.0,
    this.themeMode = 'system',
  });

  Map<String, dynamic> toJson() => {
        'provider': provider,
        'claudeKey': claudeKey,
        'geminiKey': geminiKey,
        'claudeModel': claudeModel,
        'claudeQuickModel': claudeQuickModel,
        'geminiModel': geminiModel,
        'geminiQuickModel': geminiQuickModel,
        'textScale': textScale,
        'themeMode': themeMode,
        'voiceSpeed': voiceSpeed,
        'accent': accent,
        'autoSpeak': autoSpeak,
        'showTranslation': showTranslation,
        'sessionMinutes': sessionMinutes,
        'restDays': restDays,
        'reminder': reminder,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'reminderKind': reminderKind,
        'uiLang': uiLang,
        'parentPin': parentPin,
        'dataSaver': dataSaver,
        'aiDailyLimit': aiDailyLimit,
        'highContrast': highContrast,
        'animArt': animArt,
      };
  factory AppSettings.fromJson(Map m) {
    final d = AppSettings();
    String s(String k, String def) {
      final v = '${m[k] ?? ''}'.trim();
      return v.isEmpty ? def : v;
    }

    return AppSettings(
      provider: s('provider', d.provider),
      claudeKey: '${m['claudeKey'] ?? ''}',
      geminiKey: '${m['geminiKey'] ?? ''}',
      claudeModel: s('claudeModel', d.claudeModel),
      claudeQuickModel: s('claudeQuickModel', d.claudeQuickModel),
      geminiModel: s('geminiModel', d.geminiModel),
      geminiQuickModel: s('geminiQuickModel', d.geminiQuickModel),
      textScale: double.tryParse('${m['textScale']}') ?? 1.0,
      themeMode: s('themeMode', d.themeMode),
      voiceSpeed: double.tryParse('${m['voiceSpeed']}') ?? 1.0,
      accent: s('accent', d.accent),
      autoSpeak: m['autoSpeak'] != false,
      showTranslation: m['showTranslation'] != false,
      sessionMinutes: int.tryParse('${m['sessionMinutes']}') ?? 10,
      restDays: (int.tryParse('${m['restDays']}') ?? 1).clamp(0, 2).toInt(),
      reminder: m['reminder'] == true,
      reminderHour: (int.tryParse('${m['reminderHour']}') ?? 20).clamp(0, 23).toInt(),
      reminderMinute: (int.tryParse('${m['reminderMinute']}') ?? 0).clamp(0, 59).toInt(),
      reminderKind: s('reminderKind', 'any'),
      uiLang: s('uiLang', 'ar'),
      parentPin: '${m['parentPin'] ?? ''}',
      dataSaver: m['dataSaver'] == true,
      aiDailyLimit: int.tryParse('${m['aiDailyLimit']}') ?? 0,
      highContrast: m['highContrast'] == true,
      animArt: m['animArt'] != false,
    );
  }
  AppSettings copy() => AppSettings.fromJson(toJson());
}

/// يحوّل نتيجة نصية إلى نسبة: «7/10»، «85%»، مستوى CEFR مثل «B1+»، أو درجة آيلتس «6.5»
int? scoreToPercent(String s) {
  final t = s.trim().toUpperCase();
  final frac = RegExp(r'^(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)').firstMatch(t);
  if (frac != null) {
    final a = double.parse(frac.group(1)!), b = double.parse(frac.group(2)!);
    return b == 0 ? null : (a / b * 100).round().clamp(0, 100);
  }
  final pc = RegExp(r'^(\d+(?:\.\d+)?)\s*%').firstMatch(t);
  if (pc != null) return double.parse(pc.group(1)!).round().clamp(0, 100);
  const cefr = {'PRE-A1': 10, 'A1': 20, 'A2': 35, 'B1': 50, 'B2': 68, 'C1': 84, 'C2': 95};
  for (final e in cefr.entries) {
    if (t.startsWith(e.key)) return (e.value + (t.contains('+') ? 7 : 0)).clamp(0, 100);
  }
  final band = double.tryParse(t.split(' ').first);
  if (band != null && band <= 9) return (band / 9 * 100).round();
  return null;
}

/// كل بيانات التطبيق، ومتخزنة على الجهاز نفسه.
class AppState extends ChangeNotifier {
  static const _kState = 'lisan_state_v1';
  static const _kSettings = 'lisan_settings_v1';

  Profile? profile;
  AppSettings settings = AppSettings();
  int xp = 0;
  List<String> days = []; // الأيام اللي اتختمت
  String day = dayKey();
  Map<String, int> missions = {'words': 0, 'speak': 0, 'write': 0};
  String week = weekKey();
  int weekXp = 0;
  List<Word> words = [];
  List<String> seen = []; // كل الكلمات التي ظهرت من قبل، حتى لا تتكرر
  List<Map<String, dynamic>> myStories = []; // قصص صنعها الذكاء الاصطناعي
  List<String> doneStories = []; // معرّفات القصص التي أنهيتها
  List<Map<String, dynamic>> history = []; // نتايج الكتابة والكلام
  List<String> doneLessons = []; // دروس القواعد المكتملة
  Map<String, String> cache = {}; // ذاكرة لردود الذكاء الاصطناعي (دروس القواعد، القاموس)
  Map<String, int> journey = {}; // تقدّم «رحلتي»: مفتاح الخطوة ← الدرجة
  Map<String, dynamic> journeyCfg = {}; // إعدادات الخطة: الدقائق والأيام
  Map<String, int> xpLog = {}; // نقاط كل يوم (للرسوم البيانية)
  List<Map<String, dynamic>> mistakes = []; // سجل الأخطاء: {t: نوع, w: الخطأ, r: الصواب, n: ملاحظة, d: يوم}
  Map<String, Map<String, dynamic>> srs = {}; // التكرار المتباعد: كلمة → {b: الصندوق, d: موعد المراجعة}
  List<Map<String, dynamic>> skillLog = []; // درجات المهارات: {k: المهارة, v: 0–100, d: اليوم, src: المصدر}
  List<Map<String, dynamic>> tests = []; // سجل الاختبارات: {t: النوع, v: 0–100, d: اليوم, parts: {مهارة: درجة}}
  Map<String, Map<String, int>> activity = {}; // نشاط كل أسبوع: أسبوع → {نوع: عدد}
  Map<String, int> totals = {}; // مجموع كل نوع نشاط منذ البداية (للشارات)
  Map<String, int> minutesLog = {}; // دقائق التعلّم في كل يوم
  List<Map<String, dynamic>> notes = []; // الملاحظات: {id, text, ref, d}
  List<Map<String, dynamic>> achievements = []; // الإنجازات المحققة: {id, d}
  List<String> claimed = []; // تحديات الأسبوع التي استُلمت مكافأتها: «أسبوع|معرّف»
  String lastExport = ''; // آخر نسخة احتياطية
  List<String> unlocked = []; // المكافآت المفتوحة (قصص وتحديات ونصوص إضافية)
  List<Map<String, dynamic>> bonusLog = []; // نقاط الجودة والتحسّن: {d, k, b, why}
  List<Map<String, dynamic>> certs = []; // الشهادات الداخلية: {id, t, title, v, level, d}
  Map<String, List<Map<String, dynamic>>> plan = {}; // تقويم التعلّم: يوم → [{t, done}]
  List<Map<String, dynamic>> readings = []; // نصوص القراءة المحفوظة
  Map<String, int> soundMiss = {}; // الأصوات التي تتكرر فيها أخطاء النطق
  Map<String, Map<String, int>> aiUsage = {}; // استهلاك الذكاء الاصطناعي: يوم → {n: طلبات, u: مرسَل, d: مستقبَل}
  List<Map<String, dynamic>> podcasts = []; // حلقات البودكاست المحفوظة

  // عدة متعلّمين على الجهاز نفسه: لكل متعلّم بياناته المستقلة
  static const _kUsers = 'lisan_users_v1';
  List<Map<String, dynamic>> users = []; // {id, name, kid}
  String currentUser = 'main';
  String get _stateKey => currentUser == 'main' ? _kState : '$_kState@$currentUser';

  /// رسالة قصيرة تظهر للمستخدم من أي مكان (تُضبط في main.dart)
  static void Function(String msg)? toast;

  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final us = _prefs!.getString(_kUsers);
      if (us != null) {
        final um = jsonDecode(us) as Map;
        users = _maps(um['list']);
        currentUser = '${um['cur'] ?? 'main'}';
      }
      if (users.isEmpty) users = [<String, dynamic>{'id': 'main', 'name': '', 'kid': false}];
      if (!users.any((u) => u['id'] == currentUser)) currentUser = 'main';
      final raw = _prefs!.getString(_stateKey);
      if (raw != null) {
        final m = jsonDecode(raw) as Map;
        profile = m['profile'] is Map ? Profile.fromJson(m['profile'] as Map) : null;
        xp = (m['xp'] as num?)?.toInt() ?? 0;
        days = ((m['days'] as List?) ?? []).map((e) => '$e').toList();
        day = '${m['day'] ?? dayKey()}';
        final ms = (m['missions'] as Map?) ?? {};
        missions = {
          'words': (ms['words'] as num?)?.toInt() ?? 0,
          'speak': (ms['speak'] as num?)?.toInt() ?? 0,
          'write': (ms['write'] as num?)?.toInt() ?? 0,
        };
        week = '${m['week'] ?? weekKey()}';
        weekXp = (m['weekXp'] as num?)?.toInt() ?? 0;
        words = ((m['words'] as List?) ?? []).whereType<Map>().map(Word.fromJson).toList();
        seen = ((m['seen'] as List?) ?? []).map((e) => '$e').toList();
        myStories = ((m['myStories'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        doneStories = ((m['doneStories'] as List?) ?? []).map((e) => '$e').toList();
        history = ((m['history'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        doneLessons = ((m['doneLessons'] as List?) ?? []).map((e) => '$e').toList();
        final xl = (m['xpLog'] as Map?) ?? {};
        xpLog = {for (final e in xl.entries) '${e.key}': (e.value as num?)?.toInt() ?? 0};
        mistakes = ((m['mistakes'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        final sr = (m['srs'] as Map?) ?? {};
        srs = {for (final e in sr.entries) if (e.value is Map) '${e.key}': Map<String, dynamic>.from(e.value as Map)};
        final c = (m['cache'] as Map?) ?? {};
        cache = {for (final e in c.entries) '${e.key}': '${e.value}'};
        final jr = (m['journey'] as Map?) ?? {};
        journey = {for (final e in jr.entries) '${e.key}': (e.value as num?)?.toInt() ?? 0};
        journeyCfg = Map<String, dynamic>.from((m['journeyCfg'] as Map?) ?? {});
        skillLog = _maps(m['skillLog']);
        tests = _maps(m['tests']);
        final ac = (m['activity'] as Map?) ?? {};
        activity = {
          for (final e in ac.entries)
            if (e.value is Map) '${e.key}': {for (final x in (e.value as Map).entries) '${x.key}': (x.value as num?)?.toInt() ?? 0}
        };
        totals = _ints(m['totals']);
        minutesLog = _ints(m['minutesLog']);
        notes = _maps(m['notes']);
        achievements = _maps(m['achievements']);
        claimed = ((m['claimed'] as List?) ?? []).map((e) => '$e').toList();
        lastExport = '${m['lastExport'] ?? ''}';
        _loadExtra3(m);
      }
      final rs = _prefs!.getString(_kSettings);
      if (rs != null) settings = AppSettings.fromJson(jsonDecode(rs) as Map);
      Voice.I.configure(speed: settings.voiceSpeed, accent: settings.accent);
    } catch (_) {
      // لو البيانات بايظة نبدأ من جديد بدل ما التطبيق يقع
    }
    _roll();
  }

  void _roll() {
    if (day != dayKey()) {
      day = dayKey();
      missions = {'words': 0, 'speak': 0, 'write': 0};
    }
    if (week != weekKey()) {
      week = weekKey();
      weekXp = 0;
    }
  }

  Future<void> _save() async {
    final p = _prefs ?? await SharedPreferences.getInstance();
    _prefs = p;
    await p.setString(
      _stateKey,
      jsonEncode({
        'profile': profile?.toJson(),
        'xp': xp,
        'days': days,
        'day': day,
        'missions': missions,
        'week': week,
        'weekXp': weekXp,
        'words': words.map((w) => w.toJson()).toList(),
        'seen': seen,
        'myStories': myStories,
        'doneStories': doneStories,
        'history': history,
        'doneLessons': doneLessons,
        'cache': cache,
        'journey': journey,
        'journeyCfg': journeyCfg,
        'xpLog': xpLog,
        'mistakes': mistakes,
        'srs': srs,
        ..._extra(),
      }),
    );
    await p.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  /// يُستدعى بعد كل تغيير محفوظ (للمزامنة مع الحساب)
  static void Function()? onChange;

  void _changed() {
    notifyListeners();
    _save();
    onChange?.call();
  }

  /// السلسلة المرنة: اليوم الفائت لا يقطعها ما دام في الأسبوع نفسه
  /// رصيدٌ من أيام الراحة (الإعدادات: restDays). أيام الراحة لا تُحسب في العدد.
  int get streak {
    if (days.isEmpty) return 0;
    final set = days.toSet();
    final first = days.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final now = DateTime.now();
    var d = DateTime(now.year, now.month, now.day);
    if (!set.contains(dayKey(d))) d = DateTime(d.year, d.month, d.day - 1);
    final used = <String, int>{};
    var n = 0;
    for (var guard = 0; guard < 800; guard++) {
      final k = dayKey(d);
      if (k.compareTo(first) < 0) break;
      if (set.contains(k)) {
        n++;
      } else {
        final w = weekKey(d);
        final u = used[w] ?? 0;
        if (u >= settings.restDays) break;
        used[w] = u + 1;
      }
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  /// كم يوم راحة بقي هذا الأسبوع
  int get restLeft {
    final now = DateTime.now();
    final w = weekKey();
    final set = days.toSet();
    final first = days.isEmpty ? dayKey() : days.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    var missed = 0;
    for (var i = 1; i <= 6; i++) {
      final d = DateTime(now.year, now.month, now.day - i);
      if (weekKey(d) != w || dayKey(d).compareTo(first) < 0) break;
      if (!set.contains(dayKey(d))) missed++;
    }
    return (settings.restDays - missed).clamp(0, 2).toInt();
  }

  bool done(String mission) => (missions[mission] ?? 0) > 0;

  /// يضيف نقط، ويعلّم المهمة إنها خلصت، ويرجّع رسالة تظهر للمستخدم.
  String award(int n, String mission) {
    _roll();
    xp += n;
    weekXp += n;
    _log(n);
    missions[mission] = 1;
    var msg = '+$n نقطة';
    if (missions.values.every((v) => v > 0) && !days.contains(dayKey())) {
      days.add(dayKey());
      if (days.length > 400) days = days.sublist(days.length - 400);
      msg = '🎉 جواز سفرك اتختم النهارده!';
    }
    _changed();
    return msg;
  }

  void addXp(int n) {
    _roll();
    xp += n;
    weekXp += n;
    _log(n);
    _changed();
  }

  void addWords(List<Word> list) {
    final have = words.map((w) => w.word.toLowerCase()).toSet();
    var added = 0;
    for (final w in list) {
      if (w.word.isNotEmpty && have.add(w.word.toLowerCase())) {
        words.add(w);
        added++;
      }
    }
    if (added > 0) _track('words', added);
    _changed();
  }

  /// الكلمات اللي ظهرت (محفوظة أو لأ). بنبعتها للذكاء الاصطناعي عشان ميكررهاش.
  void markSeen(Iterable<String> list) {
    final have = seen.map((e) => e.toLowerCase()).toSet();
    for (final w in list) {
      if (w.isNotEmpty && have.add(w.toLowerCase())) seen.add(w);
    }
    if (seen.length > 500) seen = seen.sublist(seen.length - 500);
    _save();
  }

  /// كل الكلمات اللي المفروض متتكررش: المحفوظة + اللي ظهرت قبل كده.
  List<String> avoidList([int max = 250]) {
    final all = <String>{...seen, ...words.map((w) => w.word)}.toList();
    return all.length > max ? all.sublist(all.length - max) : all;
  }

  void addStory(Map<String, dynamic> story) {
    myStories.insert(0, story);
    if (myStories.length > 30) myStories = myStories.sublist(0, 30);
    _changed();
  }

  void finishStory(String id) {
    if (!doneStories.contains(id)) doneStories.add(id);
    _changed();
  }

  /// يحفظ ردًا في الذاكرة (يحتفظ بآخر 120 عنصرًا فقط).
  void putCache(String key, String value) {
    cache.remove(key);
    cache[key] = value;
    while (cache.length > 120) {
      cache.remove(cache.keys.first);
    }
    _save();
  }

  /// يسجّل خطوة من «رحلتي» (يحتفظ بأفضل درجة)
  void journeyDone(String key, int score) {
    if (score > (journey[key] ?? -1)) journey[key] = score;
    notifyListeners();
    _save();
  }

  void setJourneyCfg(String k, Object v) {
    journeyCfg[k] = v;
    notifyListeners();
    _save();
  }

  void finishLesson(String id, int xpGain) {
    if (!doneLessons.contains(id)) doneLessons.add(id);
    addXp(xpGain);
  }

  void removeWord(Word w) {
    words.remove(w);
    _changed();
  }

  void addHistory(String type, String score) {
    history.add({'d': dayKey(), 'type': type, 'score': score});
    if (history.length > 200) history = history.sublist(history.length - 200);
    // درجة المهارة من النتيجة: «7/10» أو «B1+» أو «6.5»
    final skill = const {
      'email': 'write', 'free': 'write', 'cover': 'write', 'cv': 'write', 'message': 'write', 'ielts2': 'write', 'story': 'write',
      'speak': 'speak', 'ielts_sp2': 'speak', 'pron': 'speak',
      'listen': 'listen', 'summary_listen': 'listen', 'summary': 'read', 'film': 'listen', 'reading': 'read',
    }[type];
    final v = scoreToPercent(score);
    if (skill != null && v != null) {
      _quality(skill, v);
      skillLog.add({'k': skill, 'v': v, 'd': dayKey(), 'src': type});
      if (skillLog.length > 600) skillLog = skillLog.sublist(skillLog.length - 600);
      _track(skill);
    } else if (type == 'selfcheck') {
      _track('selfcheck');
    }
    _changed();
  }

  void saveProfile(Profile p) {
    profile = p;
    _syncMe();
    _changed();
  }

  void saveSettings(AppSettings s) {
    settings = s;
    Voice.I.configure(speed: s.voiceSpeed, accent: s.accent);
    _changed();
  }

  void _log(int n) {
    final k = dayKey();
    xpLog[k] = (xpLog[k] ?? 0) + n;
    if (xpLog.length > 120) xpLog.remove(xpLog.keys.first);
  }

  /// نقاط آخر [n] يومًا (الأقدم أولًا)
  List<(DateTime, int)> lastDays(int n) {
    final now = DateTime.now();
    return [
      for (var i = n - 1; i >= 0; i--)
        () {
          final d = DateTime(now.year, now.month, now.day - i);
          return (d, xpLog[dayKey(d)] ?? 0);
        }()
    ];
  }

  // ------------------------------------------------------------ سجل الأخطاء
  /// type: grammar | speak | write | vocab | listen | pron
  void addMistake(String type, String wrong, String right, [String note = '']) {
    if (wrong.trim().isEmpty && right.trim().isEmpty) return;
    mistakes.add({'t': type, 'w': wrong.trim(), 'r': right.trim(), 'n': note.trim(), 'd': dayKey()});
    if (mistakes.length > 300) mistakes = mistakes.sublist(mistakes.length - 300);
    _save();
    notifyListeners();
  }

  Map<String, int> get mistakeCounts {
    final out = <String, int>{};
    for (final m in mistakes) {
      final t = '${m['t']}';
      out[t] = (out[t] ?? 0) + 1;
    }
    return out;
  }

  // ------------------------------------------------------------ التكرار المتباعد
  // الصناديق: 0 → اليوم، 1 → بعد يوم، 2 → 3 أيام، 3 → 7 أيام، 4 → 14 يومًا، 5 → 30 يومًا
  static const _gaps = [0, 1, 3, 7, 14, 30];

  /// الكلمات المستحقة للمراجعة اليوم (الجديدة أولًا ثم الأقدم موعدًا)
  List<Word> dueWords() {
    final today = dayKey();
    final out = words.where((w) {
      final e = srs[w.word.toLowerCase()];
      return e == null || '${e['d']}'.compareTo(today) <= 0;
    }).toList();
    return out;
  }

  int boxOf(Word w) => (srs[w.word.toLowerCase()]?['b'] as num?)?.toInt() ?? 0;

  /// grade: 0 = نسيتها، 1 = صعبة، 2 = سهلة
  void review(Word w, int grade) {
    final k = w.word.toLowerCase();
    skillLog.add({'k': 'vocab', 'v': grade >= 2 ? 100 : (grade == 1 ? 60 : 15), 'd': dayKey(), 'src': 'review'});
    if (skillLog.length > 600) skillLog = skillLog.sublist(skillLog.length - 600);
    _track('review');
    var b = boxOf(w);
    if (grade == 0) {
      b = 0;
      addMistake('vocab', w.word, w.ar, 'كلمة تحتاج مراجعة');
    } else if (grade == 1) {
      b = b < 1 ? 1 : b;
    } else {
      b = (b + 1).clamp(1, _gaps.length - 1).toInt();
    }
    final now = DateTime.now();
    final due = DateTime(now.year, now.month, now.day + (grade == 0 ? 0 : _gaps[b]));
    srs[k] = {'b': b, 'd': dayKey(due)};
    if (grade > 0) {
      _roll();
      xp += 1;
      weekXp += 1;
      _log(1);
    }
    _changed();
  }

  /// كلمات «صعبة» (في الصناديق الأولى بعد مراجعتها)
  List<Word> get hardWords => words.where((w) => srs.containsKey(w.word.toLowerCase()) && boxOf(w) <= 1).toList();

  // ------------------------------------------------------------ النسخ الاحتياطي
  String exportData() => jsonEncode({
        'app': 'mada',
        'v': 1,
        'profile': profile?.toJson(),
        'xp': xp,
        'days': days,
        'words': words.map((w) => w.toJson()).toList(),
        'seen': seen,
        'myStories': myStories,
        'doneStories': doneStories,
        'history': history,
        'doneLessons': doneLessons,
        'xpLog': xpLog,
        'mistakes': mistakes,
        'srs': srs,
        ..._extra(),
      });

  /// يرجع true إذا نجحت الاستعادة
  bool importData(String raw) {
    try {
      final m = jsonDecode(raw.trim()) as Map;
      if (m['app'] != 'mada') return false;
      if (m['profile'] is Map) profile = Profile.fromJson(m['profile'] as Map);
      xp = (m['xp'] as num?)?.toInt() ?? xp;
      days = ((m['days'] as List?) ?? []).map((e) => '$e').toList();
      words = ((m['words'] as List?) ?? []).whereType<Map>().map(Word.fromJson).toList();
      seen = ((m['seen'] as List?) ?? []).map((e) => '$e').toList();
      myStories = ((m['myStories'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      doneStories = ((m['doneStories'] as List?) ?? []).map((e) => '$e').toList();
      history = ((m['history'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      doneLessons = ((m['doneLessons'] as List?) ?? []).map((e) => '$e').toList();
      final xl = (m['xpLog'] as Map?) ?? {};
      xpLog = {for (final e in xl.entries) '${e.key}': (e.value as num?)?.toInt() ?? 0};
      mistakes = ((m['mistakes'] as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      final sr = (m['srs'] as Map?) ?? {};
      srs = {for (final e in sr.entries) if (e.value is Map) '${e.key}': Map<String, dynamic>.from(e.value as Map)};
      skillLog = _maps(m['skillLog']);
      tests = _maps(m['tests']);
      totals = _ints(m['totals']);
      minutesLog = _ints(m['minutesLog']);
      notes = _maps(m['notes']);
      achievements = _maps(m['achievements']);
      _loadExtra3(m);
      _changed();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// يمسح التقدّم (النقاط والأيام والكلمات والقصص والدروس) ويُبقي الملف الشخصي والإعدادات.
  void resetProgress() {
    _wipeProgress();
    _changed();
  }

  void _wipeProgress() {
    xp = 0;
    days = [];
    missions = {'words': 0, 'speak': 0, 'write': 0};
    weekXp = 0;
    words = [];
    seen = [];
    myStories = [];
    doneStories = [];
    history = [];
    doneLessons = [];
    cache = {};
    xpLog = {};
    mistakes = [];
    srs = {};
    skillLog = [];
    tests = [];
    activity = {};
    totals = {};
    minutesLog = {};
    achievements = [];
    claimed = [];
    unlocked = [];
    bonusLog = [];
    certs = [];
    plan = {};
    readings = [];
    soundMiss = {};
    podcasts = [];
  }

  // ================================================================ التقدّم والمهارات
  static List<Map<String, dynamic>> _maps(dynamic v) =>
      ((v as List?) ?? []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  static Map<String, int> _ints(dynamic v) =>
      {for (final e in ((v as Map?) ?? {}).entries) '${e.key}': (e.value as num?)?.toInt() ?? 0};

  Map<String, dynamic> _extra() => {
        'skillLog': skillLog,
        'tests': tests,
        'activity': activity,
        'totals': totals,
        'minutesLog': minutesLog,
        'notes': notes,
        'achievements': achievements,
        'claimed': claimed,
        'lastExport': lastExport,
        'unlocked': unlocked,
        'bonusLog': bonusLog,
        'certs': certs,
        'plan': plan,
        'readings': readings,
        'soundMiss': soundMiss,
        'aiUsage': aiUsage,
        'podcasts': podcasts,
      };

  void _loadExtra3(Map m) {
    unlocked = ((m['unlocked'] as List?) ?? []).map((e) => '$e').toList();
    bonusLog = _maps(m['bonusLog']);
    certs = _maps(m['certs']);
    final pl = (m['plan'] as Map?) ?? {};
    plan = {for (final e in pl.entries) if (e.value is List) '${e.key}': _maps(e.value)};
    readings = _maps(m['readings']);
    soundMiss = _ints(m['soundMiss']);
    final au = (m['aiUsage'] as Map?) ?? {};
    aiUsage = {for (final e in au.entries) if (e.value is Map) '${e.key}': _ints(e.value)};
    podcasts = _maps(m['podcasts']);
  }

  /// المهارات الست التي نقيسها
  static const skills = ['listen', 'read', 'write', 'speak', 'grammar', 'vocab'];
  static const skillAr = {
    'listen': 'الاستماع',
    'read': 'القراءة',
    'write': 'الكتابة',
    'speak': 'التحدّث',
    'grammar': 'القواعد',
    'vocab': 'المفردات',
  };

  /// يسجّل درجة مهارة (0–100) ويعدّ النشاط في الأسبوع
  void logSkill(String k, num v, String src) {
    _quality(k, v.clamp(0, 100).round());
    skillLog.add({'k': k, 'v': v.clamp(0, 100).round(), 'd': dayKey(), 'src': src});
    if (skillLog.length > 600) skillLog = skillLog.sublist(skillLog.length - 600);
    _track(k);
    _changed();
  }

  /// يعدّ نشاطًا (للخطة الأسبوعية والتحديات والشارات) دون حفظ فوري
  void _track(String type, [int n = 1]) {
    final w = weekKey();
    final m = activity.putIfAbsent(w, () => {});
    m[type] = (m[type] ?? 0) + n;
    totals[type] = (totals[type] ?? 0) + n;
    if (activity.length > 20) {
      final keys = activity.keys.toList()..sort();
      for (final k in keys.take(activity.length - 20)) {
        activity.remove(k);
      }
    }
    _checkBadges();
  }

  /// يعدّ نشاطًا ويحفظ
  void track(String type, [int n = 1]) {
    _track(type, n);
    _changed();
  }

  int weekCount(String type, [String? week]) => activity[week ?? weekKey()]?[type] ?? 0;

  /// مستوى المهارة: متوسط آخر خمس درجات، أو null إن لم تُقس بعد
  double? skillLevel(String k) {
    final l = skillLog.where((e) => e['k'] == k).toList();
    if (l.isEmpty) return null;
    final last = l.length > 5 ? l.sublist(l.length - 5) : l;
    return last.map((e) => (e['v'] as num).toDouble()).reduce((a, b) => a + b) / last.length;
  }

  /// اتجاه التحسّن: متوسط آخر ثلاث درجات ناقص الثلاث التي قبلها
  double? skillTrend(String k) {
    final l = skillLog.where((e) => e['k'] == k).map((e) => (e['v'] as num).toDouble()).toList();
    if (l.length < 4) return null;
    final a = l.sublist(l.length - 3);
    final b = l.sublist((l.length - 6).clamp(0, l.length), l.length - 3);
    if (b.isEmpty) return null;
    return a.reduce((x, y) => x + y) / a.length - b.reduce((x, y) => x + y) / b.length;
  }

  /// أضعف مهارة: أقل درجة، أو التي لم تُقس بعد
  String get weakestSkill {
    String? best;
    double bestV = 1000;
    for (final k in skills) {
      final v = skillLevel(k) ?? -1;
      if (v < bestV) {
        bestV = v;
        best = k;
      }
    }
    return best ?? 'speak';
  }

  /// يسجّل اختبارًا كاملًا
  void addTest(String type, num score, [Map<String, num> parts = const {}]) {
    tests.add({'t': type, 'v': score.clamp(0, 100).round(), 'd': dayKey(), 'parts': {for (final e in parts.entries) e.key: e.value.round()}});
    if (tests.length > 120) tests = tests.sublist(tests.length - 120);
    for (final e in parts.entries) {
      skillLog.add({'k': e.key, 'v': e.value.clamp(0, 100).round(), 'd': dayKey(), 'src': type});
    }
    _track('test');
    final v = score.clamp(0, 100).round();
    if (v >= 70 && type != 'placement') addCert(type, v);
    _changed();
  }

  /// آخر اختبار تحديد مستوى (بالأيام)، أو null
  int? get daysSincePlacement {
    final l = tests.where((t) => t['t'] == 'placement' || t['t'] == 'diagnostic').toList();
    if (l.isEmpty) return null;
    final d = DateTime.tryParse('${l.last['d']}');
    return d == null ? null : DateTime.now().difference(d).inDays;
  }

  // ---------------------------------------------------------------- وقت التعلّم
  void addMinutes(int n) {
    final k = dayKey();
    minutesLog[k] = (minutesLog[k] ?? 0) + n;
    if (minutesLog.length > 120) {
      final keys = minutesLog.keys.toList()..sort();
      for (final x in keys.take(minutesLog.length - 120)) {
        minutesLog.remove(x);
      }
    }
    _changed();
  }

  int minutesOn(DateTime d) => minutesLog[dayKey(d)] ?? 0;

  // ---------------------------------------------------------------- الأهداف الشهرية
  int get monthXp {
    final pre = dayKey().substring(0, 7);
    return xpLog.entries.where((e) => e.key.startsWith(pre)).fold(0, (a, e) => a + e.value);
  }

  int get monthGoal => settings.sessionMinutes * 150;

  // ---------------------------------------------------------------- الشارات
  /// شارات المهارات: برونزية ٥، فضية ٢٠، ذهبية ٥٠ نشاطًا
  static const badgeSteps = [(5, 'bronze'), (20, 'silver'), (50, 'gold')];

  void _checkBadges() {
    final have = achievements.map((a) => '${a['id']}').toSet();
    for (final k in [...skills, 'film', 'lesson', 'test']) {
      final n = totals[k] ?? 0;
      for (final (need, tier) in badgeSteps) {
        final id = '$k:$tier';
        if (n >= need && !have.contains(id)) {
          achievements.add({'id': id, 'd': dayKey()});
          have.add(id);
        }
      }
    }
    final st = streak;
    for (final need in [7, 30, 100]) {
      final id = 'streak:$need';
      if (st >= need && !have.contains(id)) achievements.add({'id': id, 'd': dayKey()});
    }
  }

  // ---------------------------------------------------------------- الملاحظات
  void saveNote(String text, String ref, [String? id]) {
    if (text.trim().isEmpty) return;
    final i = id == null ? -1 : notes.indexWhere((n) => n['id'] == id);
    if (i >= 0) {
      notes[i] = {...notes[i], 'text': text.trim()};
    } else {
      notes.add({'id': '${DateTime.now().microsecondsSinceEpoch}', 'text': text.trim(), 'ref': ref, 'd': dayKey()});
    }
    _changed();
  }

  void deleteNote(String id) {
    notes.removeWhere((n) => n['id'] == id);
    _changed();
  }

  void updateWord(Word w) {
    final i = words.indexWhere((x) => x.word.toLowerCase() == w.word.toLowerCase());
    if (i < 0) return;
    words[i] = w;
    _changed();
  }

  void claim(String id, int xpGain) {
    final k = '${weekKey()}|$id';
    if (claimed.contains(k)) return;
    claimed.add(k);
    if (claimed.length > 200) claimed = claimed.sublist(claimed.length - 200);
    addXp(xpGain);
  }

  bool isClaimed(String id) => claimed.contains('${weekKey()}|$id');

  void markExported() {
    lastExport = dayKey();
    _changed();
  }

  // ===================================================================
  // الدفعة الثالثة: نقاط الجودة، المكافآت، الشهادات، التقويم، المتعلّمون
  // ===================================================================
  void commit() => _changed();

  /// نقاط إضافية على جودة الأداء والتحسّن (لا على الإكمال وحده)
  void _quality(String k, int v) {
    final prev = skillLog.where((e) => e['k'] == k).toList();
    var b = v >= 90 ? 5 : (v >= 75 ? 3 : 0);
    var why = b > 0 ? 'أداء ممتاز' : '';
    if (prev.length >= 2) {
      final last = prev.sublist(prev.length > 3 ? prev.length - 3 : 0);
      final avg = last.fold<num>(0, (a, e) => a + ((e['v'] as num?) ?? 0)) / last.length;
      if (v - avg >= 10) {
        b += 5;
        why = why.isEmpty ? 'تحسّن واضح' : '$why وتحسّن واضح';
      }
    }
    if (b == 0) return;
    _roll();
    xp += b;
    weekXp += b;
    _log(b);
    bonusLog.add({'d': dayKey(), 'k': k, 'b': b, 'why': why});
    if (bonusLog.length > 200) bonusLog = bonusLog.sublist(bonusLog.length - 200);
    final msg = '✨ +$b نقاط جودة · $why';
    Future.delayed(const Duration(milliseconds: 2400), () => AppState.toast?.call(msg));
  }

  int get bonusTotal => bonusLog.fold(0, (a, e) => a + ((e['b'] as num?)?.toInt() ?? 0));

  // ------------------------------------------------ تقويم التعلّم
  List<Map<String, dynamic>> planOn(String day) => plan[day] ?? const [];

  void addPlan(String day, String text) {
    if (text.trim().isEmpty) return;
    plan.putIfAbsent(day, () => []).add({'t': text.trim(), 'done': false});
    if (plan.length > 90) {
      final keys = plan.keys.toList()..sort();
      for (final k in keys.take(plan.length - 90)) {
        plan.remove(k);
      }
    }
    _changed();
  }

  void togglePlan(String day, int i) {
    final l = plan[day];
    if (l == null || i >= l.length) return;
    l[i]['done'] = l[i]['done'] != true;
    if (l[i]['done'] == true) {
      addXp(2);
    } else {
      _changed();
    }
  }

  void removePlan(String day, int i) {
    final l = plan[day];
    if (l == null || i >= l.length) return;
    l.removeAt(i);
    if (l.isEmpty) plan.remove(day);
    _changed();
  }

  /// عدد الكلمات التي يحين موعد مراجعتها في يوم معيّن (اليوم يشمل المتأخر)
  int dueOn(String day) {
    final today = dayKey();
    var n = 0;
    for (final w in words) {
      final e = srs[w.word.toLowerCase()];
      final d = e == null ? today : '${e['d']}';
      if (day == today ? d.compareTo(today) <= 0 : d == day) n++;
    }
    return n;
  }

  // ------------------------------------------------ المكافآت
  bool isUnlocked(String id) => unlocked.contains(id);
  void unlock(String id) {
    if (unlocked.contains(id)) return;
    unlocked.add(id);
    _changed();
  }

  // ------------------------------------------------ الشهادات الداخلية
  void addCert(String kind, int v, {String title = '', String? level}) {
    if (certs.any((c) => c['t'] == kind && c['d'] == dayKey())) return;
    certs.add({
      'id': 'MADA-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      't': kind,
      'title': title,
      'v': v,
      'level': level ?? (profile?.level ?? ''),
      'd': dayKey(),
    });
    if (certs.length > 60) certs = certs.sublist(certs.length - 60);
    Future.delayed(const Duration(milliseconds: 1200), () => AppState.toast?.call('🎓 شهادة جديدة! تجدها في «شهاداتي ونتائجي».'));
  }

  // ------------------------------------------------ نصوص القراءة المحفوظة
  void saveReading(Map<String, dynamic> r) {
    readings.removeWhere((x) => x['title'] == r['title']);
    readings.insert(0, r);
    if (readings.length > 30) readings = readings.sublist(0, 30);
    _changed();
  }

  // ------------------------------------------------ أصوات النطق
  void logSounds(Iterable<String> ids) {
    if (ids.isEmpty) return;
    for (final id in ids) {
      soundMiss[id] = (soundMiss[id] ?? 0) + 1;
    }
    _changed();
  }

  List<String> get weakSounds {
    final e = soundMiss.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.take(4).map((x) => x.key).toList();
  }

  // ------------------------------------------------ عدة متعلّمين على الجهاز
  bool get isKid => profile?.kid ?? false;
  Map<String, dynamic> get me =>
      users.firstWhere((u) => u['id'] == currentUser, orElse: () => <String, dynamic>{'id': currentUser, 'name': ''});

  String userName(Map u) {
    final n = '${u['name'] ?? ''}'.trim();
    return n.isEmpty ? (u['id'] == 'main' ? 'المتعلّم الأساسي' : 'متعلّم') : n;
  }

  Future<void> _saveUsers() async {
    final p = _prefs ?? await SharedPreferences.getInstance();
    _prefs = p;
    await p.setString(_kUsers, jsonEncode({'list': users, 'cur': currentUser}));
  }

  void _syncMe() {
    final i = users.indexWhere((u) => u['id'] == currentUser);
    if (i < 0) return;
    users[i] = {...users[i], 'name': profile?.name ?? '', 'kid': profile?.kid ?? false};
    _saveUsers();
  }

  /// ينتقل إلى متعلّم آخر: يحفظ بيانات الحالي ويحمّل بيانات الآخر
  Future<void> switchUser(String id) async {
    if (id == currentUser) return;
    await _save();
    currentUser = id;
    await _saveUsers();
    profile = null;
    _wipeProgress();
    notes = [];
    lastExport = '';
    await load();
    notifyListeners();
  }

  /// يضيف متعلّمًا جديدًا وينتقل إليه
  Future<void> addUser(String name, {bool kid = false}) async {
    final id = 'u${DateTime.now().millisecondsSinceEpoch}';
    users.add({'id': id, 'name': name.trim(), 'kid': kid});
    await _saveUsers();
    await switchUser(id);
    profile = Profile(name: name.trim(), kid: kid, level: kid ? 'pa1' : 'b1');
    _syncMe();
    _changed();
  }

  /// يحذف متعلّمًا (غير الحالي وغير الأساسي) وكل بياناته
  Future<void> removeUser(String id) async {
    if (id == currentUser || id == 'main') return;
    users.removeWhere((u) => u['id'] == id);
    final p = _prefs ?? await SharedPreferences.getInstance();
    await p.remove('$_kState@$id');
    await _saveUsers();
    notifyListeners();
  }


  // ===================================================================
  // الدفعة الرابعة: استهلاك البيانات، الفعاليات الموسمية، البودكاست
  // ===================================================================
  /// يسجّل طلب ذكاء اصطناعي وحجمه (يُستدعى من AiService)
  void logAi(int up, int down) {
    final k = dayKey();
    final m = aiUsage.putIfAbsent(k, () => {});
    m['n'] = (m['n'] ?? 0) + 1;
    m['u'] = (m['u'] ?? 0) + up;
    m['d'] = (m['d'] ?? 0) + down;
    if (aiUsage.length > 62) {
      final keys = aiUsage.keys.toList()..sort();
      for (final x in keys.take(aiUsage.length - 62)) {
        aiUsage.remove(x);
      }
    }
    _save();
  }

  int get aiToday => aiUsage[dayKey()]?['n'] ?? 0;
  bool get aiAllowed => settings.aiDailyLimit <= 0 || aiToday < settings.aiDailyLimit;

  /// استهلاك الشهر الحالي: (طلبات، كيلوبايت)
  (int, int) get aiMonth {
    final p = dayKey().substring(0, 7);
    var n = 0, b = 0;
    for (final e in aiUsage.entries) {
      if (!e.key.startsWith(p)) continue;
      n += e.value['n'] ?? 0;
      b += (e.value['u'] ?? 0) + (e.value['d'] ?? 0);
    }
    return (n, (b / 1024).round());
  }

  /// مكافأة فعالية موسمية (مرة واحدة لكل مهمة)
  bool isEventClaimed(String id) => claimed.contains('event|$id');
  void claimEvent(String id, int xpGain) {
    if (isEventClaimed(id)) return;
    claimed.add('event|$id');
    addXp(xpGain);
  }

  /// عدد مرات نوع نشاط منذ تاريخ معيّن (بالأسابيع)
  int countSince(String type, DateTime from) {
    int num(String k) {
      final p = k.split('-W');
      return p.length == 2 ? (int.tryParse(p[0]) ?? 0) * 100 + (int.tryParse(p[1]) ?? 0) : 0;
    }

    final first = num(weekKey(from));
    var n = 0;
    for (final e in activity.entries) {
      if (num(e.key) >= first) n += e.value[type] ?? 0;
    }
    return n;
  }

  void savePodcast(Map<String, dynamic> ep) {
    podcasts.removeWhere((x) => x['title'] == ep['title']);
    podcasts.insert(0, ep);
    if (podcasts.length > 20) podcasts = podcasts.sublist(0, 20);
    _changed();
  }
}

/// يوصّل AppState لأي شاشة: AppScope.of(context)
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
  static AppState read(BuildContext c) => c.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
