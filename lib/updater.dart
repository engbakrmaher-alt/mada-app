import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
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
const appVersion = '0.16.0';
const updateRepo = 'engbakrmaher-alt/mada-app';

class UpdateInfo {
  final String version, notes, page;
  final String? asset;
  UpdateInfo(this.version, this.notes, this.page, this.asset);
}

/// يقارن رقمين مثل 0.15.0 و0.16.2
bool isNewer(String a, String b) {
  List<int> p(String v) => v.replaceAll(RegExp(r'^[vV]'), '').split(RegExp(r'[.+-]')).map((e) => int.tryParse(e) ?? 0).toList();
  final x = p(a), y = p(b);
  for (var i = 0; i < 3; i++) {
    final u = i < x.length ? x[i] : 0, w = i < y.length ? y[i] : 0;
    if (u != w) return u > w;
  }
  return false;
}

class Updater {
  static UpdateInfo? latest;
  static DateTime? _last;

  /// يتحقق من آخر إصدار. token اختياري للمستودعات الخاصة.
  static Future<UpdateInfo?> check({String token = '', bool force = false}) async {
    if (!force && _last != null && DateTime.now().difference(_last!) < const Duration(minutes: 10)) return latest;
    _last = DateTime.now();
    try {
      final res = await http.get(
        Uri.parse('https://api.github.com/repos/$updateRepo/releases/latest'),
        headers: {'Accept': 'application/vnd.github+json', if (token.isNotEmpty) 'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return latest = null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (j['tag_name'] ?? '').toString();
      if (!isNewer(tag, appVersion)) return latest = null;
      String? asset;
      final want = updatePlatform == 'windows' ? '.zip' : updatePlatform == 'android' ? '.apk' : '##';
      for (final a in (j['assets'] as List? ?? [])) {
        final name = (a['name'] ?? '').toString().toLowerCase();
        if (name.endsWith(want)) {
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
    if (u != null && context.mounted) await showDialogFor(context, u);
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

  Future<void> _go() async {
    final u = widget.u;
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
            Tx('جارٍ التنزيل… ${((progress ?? 0) * 100).round()}٪', style: const TextStyle(color: MC.muted, fontSize: 12)),
          ],
          if (error != null) ...[
            const SizedBox(height: 10),
            Tx('تعذّر التحديث: $error', style: const TextStyle(color: MC.bad, fontSize: 12)),
          ],
        ]),
      ),
      actions: [
        TextButton(onPressed: progress != null ? null : () => Navigator.pop(context), child: const Tx('لاحقًا')),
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
      ]);
}
