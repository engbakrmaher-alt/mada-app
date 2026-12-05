import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

// ويندوز وأندرويد: الفيلم يُشغَّل من الجهاز إن كان منزّلًا، وإلا من الإنترنت
String? _dir;

Future<void> filmsInit() async {
  try {
    final d = await getApplicationSupportDirectory();
    _dir = '${d.path}${Platform.pathSeparator}films';
    await Directory(_dir!).create(recursive: true);
  } catch (_) {
    _dir = null;
  }
}

bool get filmsCanSave => _dir != null;

String? _path(String name) => _dir == null ? null : '$_dir${Platform.pathSeparator}$name';

bool filmSaved(String name) {
  final p = _path(name);
  return p != null && File(p).existsSync();
}

/// نسخة محلية من الفيلم: المحفوظة، أو فولدر films بجوار التطبيق أو في فولدر المشروع (على الكمبيوتر)
File? _local(String name) {
  final sep = Platform.pathSeparator;
  final candidates = [
    _path(name),
    '${File(Platform.resolvedExecutable).parent.path}${sep}films$sep$name',
    '${Directory.current.path}${sep}films$sep$name',
  ];
  for (final c in candidates) {
    if (c != null && File(c).existsSync()) return File(c);
  }
  return null;
}

VideoPlayerController filmController(String name, String url) {
  final f = _local(name);
  if (f != null) return VideoPlayerController.file(f);
  return VideoPlayerController.networkUrl(Uri.parse(url));
}

Future<String?> saveFilm(String name, String url, void Function(double) onProgress) async {
  final p = _path(name);
  if (p == null) return 'لا توجد مساحة للحفظ';
  final part = File('$p.part');
  try {
    final res = await http.Client().send(http.Request('GET', Uri.parse(url)));
    if (res.statusCode != 200) return 'تعذّر التنزيل (${res.statusCode})';
    final total = res.contentLength ?? 0;
    var got = 0;
    final sink = part.openWrite();
    await for (final chunk in res.stream) {
      sink.add(chunk);
      got += chunk.length;
      if (total > 0) onProgress(got / total);
    }
    await sink.close();
    await part.rename(p);
    return null;
  } catch (e) {
    try {
      if (part.existsSync()) part.deleteSync();
    } catch (_) {}
    return 'تعذّر التنزيل: تأكد من الإنترنت';
  }
}

Future<void> deleteFilm(String name) async {
  final p = _path(name);
  if (p != null && File(p).existsSync()) await File(p).delete();
}

int savedFilmsBytes() {
  if (_dir == null) return 0;
  try {
    return Directory(_dir!).listSync().whereType<File>().where((f) => f.path.endsWith('.mp4')).fold(0, (a, f) => a + f.lengthSync());
  } catch (_) {
    return 0;
  }
}
