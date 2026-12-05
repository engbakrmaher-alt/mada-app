import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

// =====================================================================
// 🔊 النطق على ويندوز: مكتبة flutter_tts تتسبب في إغلاق التطبيق على بعض
// أجهزة ويندوز، لذلك نستخدم محرّك الكلام المدمج في ويندوز نفسه
// (System.Speech) عبر PowerShell. لا يحتاج أي تثبيت.
// =====================================================================

bool get isWindowsDesktop => Platform.isWindows;
bool get useNativeVoice => Platform.isWindows;

Process? _proc;

const _script = r'''
Add-Type -AssemblyName System.Speech
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
  $c = $env:MADA_CULTURE
  $v = $s.GetInstalledVoices() | Where-Object { $_.Enabled -and $_.VoiceInfo.Culture.Name -like 'en*' } |
       Sort-Object { if ($_.VoiceInfo.Culture.Name -eq $c) { 0 } else { 1 } } | Select-Object -First 1
  if ($v) { $s.SelectVoice($v.VoiceInfo.Name) }
} catch {}
$s.Rate = [int]$env:MADA_RATE
$s.Speak($env:MADA_TEXT)
''';

/// ينطق النص وينتظر حتى ينتهي
Future<void> nativeSay(String text, double speed, bool slow, String culture) async {
  nativeStop();
  final rate = (((speed - 1) * 10).round() + (slow ? -4 : 0)).clamp(-10, 10).toInt();
  try {
    final p = await Process.start(
      'powershell',
      ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-Command', _script],
      environment: {'MADA_TEXT': text, 'MADA_RATE': '$rate', 'MADA_CULTURE': culture},
    );
    _proc = p;
    // نفرّغ المخرجات حتى لا تتعطل العملية
    p.stdout.drain<void>();
    p.stderr.drain<void>();
    await p.exitCode;
    if (identical(_proc, p)) _proc = null;
  } catch (_) {
    _proc = null;
  }
}

void nativeStop() {
  try {
    _proc?.kill();
  } catch (_) {}
  _proc = null;
}


// =====================================================================
// ⏰ التذكير اليومي (أندرويد وويندوز وiOS) عبر الإشعارات المحلية
// =====================================================================
final _notes = FlutterLocalNotificationsPlugin();
bool _notesReady = false;

Future<bool> _initNotes() async {
  if (_notesReady) return true;
  // نسخة الإشعارات الحالية لا تدعم ويندوز؛ التذكير يعمل على أندرويد وiOS
  if (Platform.isWindows || Platform.isLinux) return false;
  try {
    tzdata.initializeTimeZones();
    const init = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _notes.initialize(init);
    _notesReady = true;
    return true;
  } catch (_) {
    return false;
  }
}

/// يجدول تذكيرًا يوميًا في الساعة المختارة. يرجع false إن لم يُتح ذلك.
Future<bool> scheduleDailyReminder(int hour, int minute, String title, String body) async {
  if (!await _initNotes()) return false;
  try {
    if (Platform.isAndroid) {
      await _notes
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
    await _notes.cancel(7);
    final now = DateTime.now();
    var at = DateTime(now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    final when = tz.TZDateTime.from(at.toUtc(), tz.UTC);
    await _notes.zonedSchedule(
      7,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'mada_daily',
          'تذكير مدى اليومي',
          channelDescription: 'تذكير بجلسة التعلّم اليومية',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> cancelDailyReminder() async {
  if (!await _initNotes()) return;
  try {
    await _notes.cancel(7);
  } catch (_) {}
}

// =====================================================================
// 💾 حفظ الصور وملفات PDF ومشاركتها
//   • ويندوز: تُحفظ في «الصور/Mada» أو «المستندات/Mada» ويُفتح المجلد
//   • أندرويد وiOS: تُفتح نافذة المشاركة
// =====================================================================
Future<String?> saveOrShare(Uint8List bytes, String name, String mime) async {
  try {
    if (Platform.isWindows) {
      final home = Platform.environment['USERPROFILE'] ?? Directory.systemTemp.path;
      final sub = mime == 'application/pdf' ? 'Documents' : 'Pictures';
      final dir = Directory('$home\\$sub\\Mada');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final f = File('${dir.path}\\$name');
      await f.writeAsBytes(bytes, flush: true);
      try {
        await Process.start('explorer', ['/select,', f.path]);
      } catch (_) {}
      return 'حُفظ الملف في: ${f.path}';
    }
    final f = File('${Directory.systemTemp.path}/$name');
    await f.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(f.path, mimeType: mime, name: name)]);
    return null;
  } catch (e) {
    return 'تعذّر حفظ الملف: $e';
  }
}
