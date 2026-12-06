import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'state.dart';

// =====================================================================
// ☁️ خادم مدى (Supabase): الحساب، والمزامنة، والمجتمع
// المفتاح هنا «قابل للنشر» (publishable): آمن داخل التطبيق،
// والحماية كلها في سياسات قاعدة البيانات (RLS).
// =====================================================================

class Cloud {
  static const url = 'https://arnssjlavdrhgtswncub.supabase.co';
  static const key = 'sb_publishable_XQusMBd38nAjlovNTW5eBg_IZM-lEN8';

  static bool ready = false;

  static Future<void> init() async {
    try {
      await Supabase.initialize(url: url, anonKey: key);
      ready = true;
    } catch (_) {
      ready = false; // يعمل التطبيق كاملًا دون خادم
    }
  }

  static SupabaseClient get db => Supabase.instance.client;
  static User? get user => ready ? db.auth.currentUser : null;
  static bool get signedIn => user != null;
  static String get uid => user!.id;

  /// يحوّل أخطاء الخادم إلى رسالة عربية مفهومة
  static String err(Object e) {
    final m = e is AuthException
        ? e.message
        : e is PostgrestException
            ? e.message
            : '$e';
    final l = m.toLowerCase();
    if (l.contains('invalid login')) return 'البريد أو كلمة المرور غير صحيحة.';
    if (l.contains('already registered') || l.contains('already been registered')) return 'هذا البريد مسجّل من قبل؛ سجّل الدخول.';
    if (l.contains('password should be') || l.contains('weak')) return 'كلمة المرور قصيرة: ٦ أحرف على الأقل.';
    if (l.contains('email not confirmed')) return 'لم يُفعَّل البريد بعد. افتح رسالة التفعيل في بريدك.';
    if (l.contains('confirmation email')) return 'تعذّر إرسال رسالة التفعيل. أوقف «Confirm email» من لوحة Supabase (انظر الشرح).';
    if (l.contains('rate limit')) return 'محاولات كثيرة؛ انتظر قليلًا ثم حاول.';
    if (l.contains('slow down')) return 'تمهّل قليلًا: رسائل كثيرة في وقت قصير.';
    if (l.contains('links and contact')) return 'لحمايتك: لا روابط ولا أرقام هواتف ولا بريد في الرسائل.';
    if (l.contains('inappropriate')) return 'الرسالة تحتوي كلمات غير لائقة.';
    if (l.contains('room not allowed')) return 'لا يمكنك الكتابة في هذه الغرفة.';
    if (l.contains('group not found')) return 'لا توجد مجموعة بهذا الرمز.';
    if (l.contains('friend not found')) return 'لا يوجد متعلّم بهذا الرمز.';
    if (l.contains('own code')) return 'هذا رمزك أنت!';
    if (l.contains('kids accounts')) return 'حسابات الصغار تستخدم المجموعات فقط.';
    if (l.contains('socketexception') || l.contains('failed host lookup') || l.contains('clientexception') || l.contains('network')) {
      return 'لا يوجد اتصال بالإنترنت الآن. ستُحفظ تغييراتك وتُزامن لاحقًا.';
    }
    if (l.contains('row-level security') || l.contains('violates')) return 'العملية غير مسموحة.';
    return m;
  }

  // ------------------------------------------------------------ الحساب
  static Future<void> signUp(String email, String password, String name, AppState s) async {
    final p = s.profile;
    await db.auth.signUp(email: email.trim(), password: password, data: {
      'display_name': name.trim().isEmpty ? (p?.name ?? 'متعلّم') : name.trim(),
      'is_kid': p?.kid ?? false,
      'level': p?.level ?? 'b1',
    });
    if (signedIn) await afterLogin(s);
  }

  static Future<void> signIn(String email, String password, AppState s) async {
    await db.auth.signInWithPassword(email: email.trim(), password: password);
    await afterLogin(s);
  }

  static Future<void> signOut() async {
    try {
      await db.auth.signOut();
    } catch (_) {}
  }

  /// بعد الدخول: نحدّث الملف العام ونزامن
  static Future<void> afterLogin(AppState s) async {
    await updateProfile(s);
    await sync(s, interactive: true);
  }

  static Future<Map<String, dynamic>?> myProfile() async {
    if (!signedIn) return null;
    return await db.from('profiles').select().eq('id', uid).maybeSingle();
  }

  static Future<void> updateProfile(AppState s, {Map<String, dynamic> extra = const {}}) async {
    if (!signedIn) return;
    final p = s.profile;
    await db.from('profiles').update({
      if (p != null && p.name.trim().isNotEmpty) 'display_name': p.name.trim().substring(0, p.name.trim().length.clamp(0, 40)),
      'level': p?.level ?? 'b1',
      'is_kid': p?.kid ?? false,
      'last_seen': DateTime.now().toUtc().toIso8601String(),
      ...extra,
    }).eq('id', uid);
  }

  // ------------------------------------------------------------ المزامنة (9.4 و9.5)
  static String _k(AppState s) => 'lisan_cloud_${s.currentUser}';

  static Future<(String, bool)> _meta(AppState s) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_k(s));
    if (raw == null) return ('', true);
    final m = jsonDecode(raw) as Map;
    return ('${m['at'] ?? ''}', m['dirty'] != false);
  }

  static Future<void> _setMeta(AppState s, String at, bool dirty) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_k(s), jsonEncode({'at': at, 'dirty': dirty}));
  }

  /// يُستدعى عند كل تغيير محلي: هناك ما يحتاج إلى رفع
  static Future<void> markDirty(AppState s) async {
    final (at, _) = await _meta(s);
    await _setMeta(s, at, true);
  }

  static Future<String> lastSync(AppState s) async => (await _meta(s)).$1;

  static bool _busy = false;

  /// المزامنة: ترفع التغييرات المحلية، أو تجلب الأحدث من الخادم.
  /// interactive: عند الدخول لأول مرة، إن وُجدت بيانات على الخادم وأخرى محلية، نأخذ صاحبة النقاط الأكثر.
  /// ترجع رسالة قصيرة أو null.
  static Future<String?> sync(AppState s, {bool interactive = false}) async {
    if (!signedIn || _busy) return null;
    _busy = true;
    try {
      final (at, dirty) = await _meta(s);
      // توفير الاستهلاك: نقرأ التاريخ فقط، ولا ننزّل البيانات كاملة إلا إذا كانت أحدث
      var row = await db.from('user_state').select('updated_at').eq('user_id', uid).maybeSingle();
      final remoteAt = row == null ? '' : '${row['updated_at']}';
      final remoteNewer = remoteAt.isNotEmpty && (at.isEmpty || DateTime.parse(remoteAt).isAfter(DateTime.parse(at)));
      if (remoteNewer && (!dirty || interactive)) {
        row = await db.from('user_state').select('updated_at, data').eq('user_id', uid).maybeSingle();
      }
      if (remoteNewer && row != null && row['data'] != null && (!dirty || (interactive && _xpOf(row['data']) > s.xp))) {
        final ok = s.importData(jsonEncode(row['data']));
        await _setMeta(s, remoteAt, false);
        await pushSummary(s);
        return ok ? 'جُلبت بياناتك من حسابك ✓' : 'تعذّر قراءة بيانات الحساب';
      }
      if (dirty || row == null) {
        final now = DateTime.now().toUtc().toIso8601String();
        await db.from('user_state').upsert({
          'user_id': uid,
          'data': jsonDecode(s.exportData()),
          'device': _device(),
          'updated_at': now,
        });
        await _setMeta(s, now, false);
        await pushSummary(s);
        return 'رُفعت بياناتك إلى حسابك ✓';
      }
      return null;
    } catch (e) {
      return err(e);
    } finally {
      _busy = false;
    }
  }

  static int _xpOf(dynamic data) => data is Map ? ((data['xp'] as num?)?.toInt() ?? 0) : 0;

  static String _device() => kIsWeb ? 'web' : defaultTargetPlatform.name;

  /// ملخص التقدّم للمعلّم ووليّ الأمر، ونقاط الأسبوع للمسابقات
  static Future<void> pushSummary(AppState s) async {
    if (!signedIn) return;
    final now = DateTime.now();
    var mins = 0;
    for (var i = 0; i < 7; i++) {
      mins += s.minutesLog[dayKey(now.subtract(Duration(days: i)))] ?? 0;
    }
    await db.from('progress_summary').upsert({
      'user_id': uid,
      'xp': s.xp,
      'week_xp': s.weekXp,
      'streak': s.streak,
      'level': s.profile?.level ?? '',
      'words': s.words.length,
      'minutes_week': mins,
      'tests': s.tests.length,
      'skills': {for (final k in AppState.skills) k: s.skillLevel(k)?.round()},
      'recent': [for (final h in s.history.reversed.take(6)) {'d': h['d'], 'type': h['type'], 'score': h['score']}],
      'updated_at': now.toUtc().toIso8601String(),
    });
    await db.from('weekly_scores').upsert({
      'user_id': uid,
      'week': weekKey(),
      'xp': s.weekXp.clamp(0, 99999),
      'updated_at': now.toUtc().toIso8601String(),
    });
    await pushChallenges(s);
  }

  // ------------------------------------------------------------ أسماء المستخدمين (للدردشة)
  static final Map<String, Map<String, dynamic>> _people = {};
  static Future<Map<String, Map<String, dynamic>>> people(Iterable<String> ids) async {
    final need = ids.where((i) => !_people.containsKey(i)).toSet().toList();
    if (need.isNotEmpty) {
      final rows = await db.from('profiles').select('id, display_name, avatar, level').inFilter('id', need);
      for (final r in rows) {
        _people['${r['id']}'] = r;
      }
    }
    return _people;
  }

  static Map<String, dynamic>? person(String id) => _people[id];

  // ------------------------------------------------------------ تقارير الأعطال
  static final Set<String> _sentErrors = {};
  static int _errorsThisRun = 0;

  /// يرسل وصف العطل إلى الخادم (مرة واحدة لكل خطأ، و٢٠ خطأ كحدّ أقصى في كل تشغيل)
  static Future<void> reportCrash(Object error, StackTrace? stack, String version) async {
    if (!ready || _errorsThisRun >= 20) return;
    final e = '$error';
    final key = e.length > 200 ? e.substring(0, 200) : e;
    if (!_sentErrors.add(key)) return;
    _errorsThisRun++;
    String cut(String s, int n) => s.length > n ? s.substring(0, n) : s;
    try {
      await db.from('crash_reports').insert({
        'app_version': cut(version, 40),
        'platform': cut(_device(), 40),
        'error': cut(e, 2000),
        'stack': cut('${stack ?? ''}', 8000),
        if (signedIn) 'user_id': uid,
      });
    } catch (_) {}
  }

  // ------------------------------------------------------------ التحديات
  static Future<List<Map<String, dynamic>>> challenges() async {
    if (!signedIn) return [];
    final r = await db.from('challenges').select().order('created_at', ascending: false).limit(50);
    final list = List<Map<String, dynamic>>.from(r);
    await people(list.expand((c) => ['${c['creator']}', '${c['opponent']}']));
    return list;
  }

  static Future<void> createChallenge(String opponent, String kind, int target, int days) =>
      db.from('challenges').insert({'opponent': opponent, 'kind': kind, 'target': target, 'days': days});

  static Future<void> respondChallenge(String id, bool accept) =>
      db.rpc('respond_challenge', params: {'p_id': id, 'p_accept': accept});

  static Future<void> cancelChallenge(String id) => db.from('challenges').delete().eq('id', id);

  /// يحدّث تقدّمي في كل التحديات النشطة (يُستدعى مع المزامنة)
  static Future<void> pushChallenges(AppState s) async {
    if (!signedIn) return;
    try {
      final list = await db.from('challenges').select().eq('status', 'active');
      for (final c in list) {
        final from = DateTime.tryParse('${c['starts_at']}')?.toLocal();
        if (from == null) continue;
        await db.rpc('challenge_progress', params: {'p_id': c['id'], 'p_value': challengeValue(s, '${c['kind']}', from)});
      }
    } catch (_) {}
  }

  /// قيمة تقدّمي في نوع تحدٍّ منذ تاريخ البدء
  static int challengeValue(AppState s, String kind, DateTime from) {
    final start = dayKey(from);
    switch (kind) {
      case 'words':
        return s.words.where((w) => w.date.compareTo(start) >= 0).length;
      case 'minutes':
        return s.minutesLog.entries.where((e) => e.key.compareTo(start) >= 0).fold(0, (a, e) => a + e.value);
      default:
        return s.xpLog.entries.where((e) => e.key.compareTo(start) >= 0).fold(0, (a, e) => a + e.value);
    }
  }

  // ------------------------------------------------------------ الدوري الأسبوعي
  static Future<List<Map<String, dynamic>>> league() async {
    if (!signedIn) return [];
    final r = await db.rpc('league', params: {'p_week': weekKey()});
    return List<Map<String, dynamic>>.from(r as List);
  }

  static Future<void> setInLeague(bool v) => db.from('profiles').update({'in_league': v}).eq('id', uid);
}
