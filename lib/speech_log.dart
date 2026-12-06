import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
// 📈 سجلّ كلامك: كل تمرين محادثة يحفظ (التاريخ، السرعة، الحشو، الدرجة، مقتطف)
// لتقارن نفسك اليوم بنفسك قبل شهر.
// =====================================================================

class SpeechEntry {
  final DateTime date;
  final int wpm, fillers, words;
  final int? score;
  final String src, text;
  const SpeechEntry(this.date, this.wpm, this.fillers, this.words, this.score, this.src, this.text);

  Map<String, dynamic> toJson() =>
      {'d': date.toIso8601String(), 'w': wpm, 'f': fillers, 'n': words, if (score != null) 's': score, 'src': src, 't': text};

  static SpeechEntry fromJson(Map m) => SpeechEntry(
        DateTime.tryParse('${m['d']}') ?? DateTime(2026),
        (m['w'] as num?)?.toInt() ?? 0,
        (m['f'] as num?)?.toInt() ?? 0,
        (m['n'] as num?)?.toInt() ?? 0,
        (m['s'] as num?)?.toInt(),
        '${m['src'] ?? ''}',
        '${m['t'] ?? ''}',
      );
}

class SpeechLog {
  static const _k = 'mada_speech_log';

  static Future<List<SpeechEntry>> all() async {
    final p = await SharedPreferences.getInstance();
    try {
      return [for (final m in jsonDecode(p.getString(_k) ?? '[]') as List) SpeechEntry.fromJson(m as Map)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> add(SpeechEntry e) async {
    if (e.words < 5) return;
    final list = await all();
    list.add(e);
    final keep = list.length > 300 ? list.sublist(list.length - 300) : list;
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode([for (final x in keep) x.toJson()]));
  }
}

/// مقارنة البداية بالآن: متوسط أول ٣ تسجيلات مقابل آخر ٣
({double wpmFrom, double wpmTo, double fillFrom, double fillTo})? compareSpeech(List<SpeechEntry> list) {
  if (list.length < 2) return null;
  final n = list.length >= 6 ? 3 : 1;
  double avg(Iterable<num> v) => v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
  final first = list.take(n), last = list.skip(list.length - n);
  // الحشو لكل ١٠٠ كلمة حتى تكون المقارنة عادلة
  double fill(Iterable<SpeechEntry> x) => avg(x.map((e) => e.words == 0 ? 0 : e.fillers * 100 / e.words));
  return (
    wpmFrom: avg(first.map((e) => e.wpm)),
    wpmTo: avg(last.map((e) => e.wpm)),
    fillFrom: fill(first),
    fillTo: fill(last),
  );
}

/// عدد كلمات الجملة كما تُسمع (الاختصارات مثل don't كلمة واحدة)
int spokenWordCount(String s) => s.replaceAll(RegExp(r"[^A-Za-z0-9' ]"), ' ').split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
