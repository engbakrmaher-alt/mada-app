import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// =====================================================================
// 🧭 الواجهة التكيّفية: نعدّ الصفحات التي تفتحها (على جهازك فقط)
// لنضع أكثرها استخدامًا في المقدّمة. يمكن مسح السجل من «ذكاء التعلّم».
// =====================================================================
class UsageCounter {
  static const _k = 'mada_usage';
  static Map<String, int>? _cache;

  static Future<Map<String, int>> all() async {
    if (_cache != null) return _cache!;
    final p = await SharedPreferences.getInstance();
    try {
      _cache = Map<String, int>.from((jsonDecode(p.getString(_k) ?? '{}') as Map).map((k, v) => MapEntry('$k', (v as num).toInt())));
    } catch (_) {
      _cache = {};
    }
    return _cache!;
  }

  static Future<void> hit(String title) async {
    try {
      final m = await all();
      m[title] = (m[title] ?? 0) + 1;
      final p = await SharedPreferences.getInstance();
      await p.setString(_k, jsonEncode(m));
    } catch (_) {}
  }

  static Future<void> clear() async {
    _cache = {};
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
  }

  /// الأكثر استخدامًا من بين عناوين معيّنة (مرتان على الأقل)
  static Future<List<String>> top(Iterable<String> among, {int n = 6}) async {
    final m = await all();
    final l = among.where((t) => (m[t] ?? 0) >= 2).toList()..sort((a, b) => (m[b] ?? 0).compareTo(m[a] ?? 0));
    return l.take(n).toList();
  }
}
