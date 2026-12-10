import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// نص إصدار Dart (فيه نوع المعالج مثل android_arm64)
String get dartVersion => Platform.version;

/// اسم المنصة لاختيار الملف المناسب من الإصدار
String get updatePlatform => Platform.isWindows
    ? 'windows'
    : Platform.isAndroid
        ? 'android'
        : 'other';

Future<File> _download(String url, String name, void Function(double) onProgress) async {
  final dir = await getTemporaryDirectory();
  final f = File('${dir.path}${Platform.pathSeparator}$name');
  final req = http.Request('GET', Uri.parse(url))..headers['Accept'] = 'application/octet-stream';
  final res = await http.Client().send(req);
  if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
  final total = res.contentLength ?? 0;
  var got = 0;
  final sink = f.openWrite();
  await for (final chunk in res.stream) {
    sink.add(chunk);
    got += chunk.length;
    if (total > 0) onProgress(got / total);
  }
  await sink.close();
  return f;
}

/// ينزّل التحديث ويثبّته. يعيد null عند النجاح، أو 'open' لفتح الرابط في المتصفح، أو رسالة خطأ.
Future<String?> installUpdate(String url, void Function(double) onProgress) async {
  try {
    if (Platform.isWindows) {
      final zip = await _download(url, 'mada_update.zip', onProgress);
      final appDir = File(Platform.resolvedExecutable).parent.path;
      final exe = '$appDir\\Mada.exe';
      final bat = File('${zip.parent.path}\\mada_update.bat');
      final vbs = File('${zip.parent.path}\\mada_update.vbs');
      // سكربت مخفي تمامًا (بلا نوافذ سوداء): يتأكد من إغلاق التطبيق، يفكّ الملفات الجديدة فوق القديمة، ثم يعيد تشغيله
      await bat.writeAsString('@echo off\r\n'
          'timeout /t 1 /nobreak >nul\r\n'
          'taskkill /F /PID $pid >nul 2>&1\r\n'
          'timeout /t 1 /nobreak >nul\r\n'
          // tar المدمج في ويندوز أسرع بكثير من Expand-Archive؛ والأخير احتياطي
          'tar -xf "${zip.path}" -C "$appDir" >nul 2>&1 || powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "Expand-Archive -Force -LiteralPath \'${zip.path}\' -DestinationPath \'$appDir\'"\r\n'
          'if exist "$exe" (start "" "$exe") else (start "" "${Platform.resolvedExecutable}")\r\n'
          'del "${vbs.path}" >nul 2>&1\r\n'
          'del "%~f0"\r\n');
      // wscript يشغّل الملف بنافذة مخفية (0)
      // رسالة صغيرة تختفي وحدها بعد ٦ ثوانٍ حتى لا يفتح المستخدم التطبيق بنفسه أثناء التثبيت
      await vbs.writeAsString('Set s = CreateObject("WScript.Shell")\r\n'
          's.Run "cmd /c ""${bat.path}""", 0, False\r\n'
          's.Popup "Mada is updating... Please wait, it will reopen by itself in a few seconds. Do not open it manually.", 6, "Mada", 64\r\n');
      try {
        await Process.start('wscript', [vbs.path], mode: ProcessStartMode.detached);
      } catch (_) {
        await Process.start('cmd', ['/c', bat.path], mode: ProcessStartMode.detached); // احتياطي
      }
      // نُغلق التطبيق فورًا: exit() قد يعلّق النافذة سوداء على ويندوز
      await Future.delayed(const Duration(milliseconds: 1200));
      Process.killPid(pid, ProcessSignal.sigkill);
      exit(0);
    }
    if (Platform.isAndroid) {
      final apk = await _download(url, 'mada_update.apk', onProgress);
      final r = await OpenFilex.open(apk.path, type: 'application/vnd.android.package-archive');
      if (r.type != ResultType.done) return 'open';
      return null;
    }
    return 'open';
  } catch (e) {
    return '$e';
  }
}

RandomAccessFile? _instanceLock;

/// ويندوز: نسخة واحدة فقط من التطبيق. إن كانت هناك نسخة مفتوحة بالفعل (أو قيد الفتح بعد التحديث) تُغلق الجديدة
void _singleInstance() {
  try {
    final f = File('${Directory.systemTemp.path}\\mada_instance.lock');
    final raf = f.openSync(mode: FileMode.write);
    raf.lockSync(FileLock.exclusive); // غير حاجز: يرمي خطأ إن كانت نسخة أخرى تحمل القفل
    _instanceLock = raf;
  } on FileSystemException {
    exit(0);
  } catch (_) {}
}

/// ويندوز: الانتقال من lisan.exe إلى Mada.exe.
/// إن شُغّل التطبيق باسمه القديم وكان Mada.exe بجواره، نفتح الجديد ونغلق القديم؛
/// وإن شُغّل باسمه الجديد نحذف النسخة القديمة بعد قليل.
Future<void> windowsExeMigration() async {
  if (!Platform.isWindows) return;
  _singleInstance();
  try {
    final me = File(Platform.resolvedExecutable);
    final dir = me.parent.path;
    final name = me.uri.pathSegments.last.toLowerCase();
    final mada = File('$dir\\Mada.exe'), old = File('$dir\\lisan.exe');
    if (name == 'lisan.exe' && mada.existsSync()) {
      await Process.start(mada.path, const [], mode: ProcessStartMode.detached);
      exit(0);
    }
    if (name == 'mada.exe' && old.existsSync()) {
      Future.delayed(const Duration(seconds: 5), () {
        try {
          old.deleteSync();
        } catch (_) {}
      });
    }
  } catch (_) {}
}
