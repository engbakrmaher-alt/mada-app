import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'platform/update_stub.dart'
    if (dart.library.io) 'platform/update_io.dart'
    if (dart.library.js_interop) 'platform/update_stub.dart';
import 'theme.dart';
import 'widgets.dart';

// =====================================================================
// 🔄 التحديث من GitHub: كل إصدار جديد ترفعه (وسم v*) يُبنى تلقائيًا
// ويظهر هنا فورًا. غيّر رقم الإصدار هنا وفي pubspec.yaml معًا.
// =====================================================================
const appVersion = '0.26.1';
const updateRepo = 'engbakrmaher-alt/mada-app';

class UpdateInfo {
  final String version, notes, page;
  final String? asset;
  UpdateInfo(this.version, this.notes, this.page, this.asset);
}

/// يقارن إصدارين مثل 0.16.0 و0.17.0-beta.2: النهائي أحدث من التجريبي للرقم نفسه
bool isNewer(String a, String b) {
  (List<int>, String?) p(String v) {
    final s = v.replaceAll(RegExp(r'^[vV]'), '').split('+').first;
    final dash = s.indexOf('-');
    final core = (dash < 0 ? s : s.substring(0, dash)).split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (core.length < 3) {
      core.add(0);
    }
    return (core, dash < 0 ? null : s.substring(dash + 1));
  }

  final (x, xp) = p(a);
  final (y, yp) = p(b);
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] > y[i];
  }
  if (xp == null) return yp != null; // نهائي مقابل تجريبي
  if (yp == null) return false;
  final xn = int.tryParse(RegExp(r'(\d+)$').firstMatch(xp)?.group(1) ?? '') ?? 0;
  final yn = int.tryParse(RegExp(r'(\d+)$').firstMatch(yp)?.group(1) ?? '') ?? 0;
  return xn > yn;
}

/// اسم ملف التحديث المناسب لهذا الجهاز
List<String> wantedAssets(String platform, String dartVersion) {
  if (platform == 'windows') return const ['mada-windows.zip'];
  if (platform == 'android') {
    final v = dartVersion.toLowerCase();
    final abi = v.contains('arm64')
        ? 'arm64'
        : v.contains('x64')
            ? 'x64'
            : v.contains('arm')
                ? 'arm32'
                : '';
    return [if (abi.isNotEmpty) 'mada-android-$abi.apk', 'mada-android.apk'];
  }
  return const [];
}

/// تُستدعى عند بدء التشغيل (ويندوز: الانتقال إلى Mada.exe)
Future<void> startupMigration() => windowsExeMigration();

class Updater {
  static UpdateInfo? latest;
  static DateTime? _last;

  /// استقبال النسخ التجريبية (يُحفظ على الجهاز)
  static bool beta = false;
  static Future<void> loadPrefs() async {
    final p = await SharedPreferences.getInstance();
    beta = p.getBool('mada_beta') ?? false;
  }

  static Future<void> setBeta(bool v) async {
    beta = v;
    _last = null;
    final p = await SharedPreferences.getInstance();
    await p.setBool('mada_beta', v);
  }

  /// يتحقق من آخر إصدار (أو آخر نسخة تجريبية إن فُعّلت). token اختياري للمستودعات الخاصة.
  static Future<UpdateInfo?> check({String token = '', bool force = false}) async {
    if (!force && _last != null && DateTime.now().difference(_last!) < const Duration(minutes: 10)) return latest;
    _last = DateTime.now();
    try {
      final headers = {'Accept': 'application/vnd.github+json', if (token.isNotEmpty) 'Authorization': 'Bearer $token'};
      Map<String, dynamic>? j;
      if (beta) {
        final res = await http
            .get(Uri.parse('https://api.github.com/repos/$updateRepo/releases?per_page=15'), headers: headers)
            .timeout(const Duration(seconds: 12));
        if (res.statusCode != 200) return latest = null;
        for (final r in (jsonDecode(res.body) as List).cast<Map<String, dynamic>>()) {
          if (r['draft'] == true) continue;
          if (j == null || isNewer('${r['tag_name']}', '${j['tag_name']}')) j = r;
        }
      } else {
        final res = await http
            .get(Uri.parse('https://api.github.com/repos/$updateRepo/releases/latest'), headers: headers)
            .timeout(const Duration(seconds: 12));
        if (res.statusCode != 200) return latest = null;
        j = jsonDecode(res.body) as Map<String, dynamic>;
      }
      if (j == null) return latest = null;
      final tag = (j['tag_name'] ?? '').toString();
      if (!isNewer(tag, appVersion)) return latest = null;
      String? asset;
      final assets = (j['assets'] as List? ?? []).cast<Map<String, dynamic>>();
      for (final want in wantedAssets(updatePlatform, dartVersion)) {
        final a = assets.where((a) => '${a['name']}'.toLowerCase() == want).firstOrNull;
        if (a != null) {
          asset = token.isEmpty ? a['browser_download_url'] : a['url'];
          break;
        }
      }
      return latest = UpdateInfo(tag.replaceAll(RegExp(r'^[vV]'), ''), (j['body'] ?? '').toString(), (j['html_url'] ?? '').toString(), asset);
    } catch (_) {
      return latest = null;
    }
  }

  /// نافذة التحديث: الملاحظات + زر التنزيل مع شريط تقدّم
  static Future<void> showDialogFor(BuildContext context, UpdateInfo u) => showDialog(
        context: context,
        builder: (c) => _UpdateDialog(u: u),
      );

  /// فحص صامت عند فتح التطبيق: إن وُجد إصدار أحدث تظهر نافذة التحديث
  static Future<void> autoCheck(BuildContext context) async {
    if (kIsWeb) return; // نسخة الويب تُحدَّث تلقائيًا مع كل نشر
    final u = await check();
    if (u == null || !context.mounted) return;
    // «لاحقًا» تؤجّل النافذة يومًا كاملًا حتى لا تتكرر مع كل فتح
    final p = await SharedPreferences.getInstance();
    final snooze = p.getInt('mada_upd_snooze') ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - snooze < const Duration(hours: 24).inMilliseconds) return;
    if (context.mounted) await showDialogFor(context, u);
  }
}

class _UpdateDialog extends StatefulWidget {
  final UpdateInfo u;
  const _UpdateDialog({required this.u});
  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  double? progress;
  String? error;

  String? _tried; // آخر إصدار حاول المستخدم تثبيته (إن عاد الإصدار نفسه فالتثبيت لم يكتمل)

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _tried = p.getString('mada_upd_tried'));
    });
  }

  Future<void> _later() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('mada_upd_snooze', DateTime.now().millisecondsSinceEpoch);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _go() async {
    final u = widget.u;
    (await SharedPreferences.getInstance()).setString('mada_upd_tried', u.version);
    if (u.asset == null) {
      await launchUrl(Uri.parse(u.page), mode: LaunchMode.externalApplication);
      return;
    }
    setState(() {
      progress = 0;
      error = null;
    });
    final r = await installUpdate(u.asset!, (p) {
      if (mounted) setState(() => progress = p);
    });
    if (!mounted) return;
    if (r == 'open') {
      await launchUrl(Uri.parse(u.asset!), mode: LaunchMode.externalApplication);
      if (mounted) Navigator.pop(context);
    } else if (r != null) {
      setState(() {
        progress = null;
        error = r;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.u;
    return AlertDialog(
      icon: const Icon(Icons.system_update_rounded, color: MC.coral, size: 36),
      title: Tx('إصدار جديد: ${u.version}'),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Tx('إصدارك الحالي: $appVersion', style: const TextStyle(color: MC.muted)),
          if (u.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(child: Text(u.notes.trim(), style: const TextStyle(height: 1.5))),
            ),
          ],
          if (progress != null) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(value: progress == 0 ? null : progress, minHeight: 8, borderRadius: BorderRadius.circular(9), color: MC.coral),
            const SizedBox(height: 6),
            Tx(
              (progress ?? 0) >= 0.999
                  ? 'اكتمل التنزيل. جارٍ التثبيت… سيُغلق التطبيق ويُعاد فتحه تلقائيًا خلال ثوانٍ.'
                  : 'جارٍ التنزيل… ${((progress ?? 0) * 100).round()}٪',
              style: const TextStyle(color: MC.muted, fontSize: 12),
            ),
          ],
          if (_tried == u.version && progress == null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: MC.goldSoft, borderRadius: BorderRadius.circular(12)),
              child: Tx(
                updatePlatform == 'android'
                    ? 'يبدو أن التثبيت السابق لم يكتمل. بعد التنزيل اضغط «تثبيت» في شاشة الهاتف، وإن طلب الهاتف إذنًا فاسمح لـ Mada بتثبيت التطبيقات ثم ارجع واضغط «حدّث الآن» مرة أخرى.'
                    : 'يبدو أن التثبيت السابق لم يكتمل. اضغط «حدّث الآن» وانتظر بضع ثوانٍ حتى يُعاد فتح التطبيق وحده.',
                style: const TextStyle(fontSize: 12.5, height: 1.5),
              ),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 10),
            Tx('تعذّر التحديث: $error', style: const TextStyle(color: MC.bad, fontSize: 12)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: progress != null ? null : _later, child: const Tx('لاحقًا')),
        FilledButton.icon(
          onPressed: progress != null ? null : _go,
          icon: const Icon(Icons.download_rounded),
          label: const Tx('حدّث الآن'),
        ),
      ],
    );
  }
}

/// بطاقة «التحديثات» في الإعدادات
class UpdateCard extends StatefulWidget {
  const UpdateCard({super.key});
  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<UpdateCard> {
  bool busy = false;
  String? msg;

  Future<void> _check() async {
    setState(() {
      busy = true;
      msg = null;
    });
    final u = await Updater.check(force: true);
    if (!mounted) return;
    setState(() {
      busy = false;
      msg = u == null ? 'أنت على أحدث إصدار.' : null;
    });
    if (u != null) await Updater.showDialogFor(context, u);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Tx('الإصدار الحالي: $appVersion', style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: busy ? null : _check,
          icon: busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
              : const Icon(Icons.system_update_rounded),
          label: const Tx('تحقّق من التحديثات'),
        ),
        if (msg != null) ...[
          const SizedBox(height: 8),
          Tx(msg!, style: const TextStyle(color: MC.teal)),
        ],
        if (!kIsWeb)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: Updater.beta,
            title: const Tx('استقبل النسخ التجريبية'),
            subtitle: const Tx('جرّب الميزات الجديدة قبل الجميع (قد تحتوي أخطاء).'),
            onChanged: (v) async {
              await Updater.setBeta(v);
              if (mounted) setState(() {});
            },
          ),
      ]);
}
