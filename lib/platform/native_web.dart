import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

// =====================================================================
// 🔊 النطق في المتصفح مباشرة عبر speechSynthesis (أكثر ثباتًا من الإضافة).
// =====================================================================

bool get useNativeVoice => true;
bool get isWindowsDesktop => false;

Completer<void>? _done;

Future<void> nativeSay(String text, double speed, bool slow, String culture) async {
  nativeStop();
  try {
    final synth = globalContext['speechSynthesis'];
    final ctor = globalContext['SpeechSynthesisUtterance'];
    if (synth == null || ctor == null) return;
    final u = (ctor as JSFunction).callAsConstructor<JSObject>(text.toJS);
    u['lang'] = culture.toJS;
    u['rate'] = ((slow ? 0.62 : 0.95) * speed).toJS;
    // نختار صوتًا إنجليزيًا إن وُجد
    try {
      final voices = (synth as JSObject).callMethod<JSArray<JSObject>>('getVoices'.toJS).toDart;
      JSObject? pick;
      for (final v in voices) {
        final lang = (v['lang'] as JSString?)?.toDart ?? '';
        if (lang == culture || lang.replaceAll('_', '-') == culture) {
          pick = v;
          break;
        }
        if (pick == null && lang.startsWith('en')) pick = v;
      }
      if (pick != null) u['voice'] = pick;
    } catch (_) {}
    final c = Completer<void>();
    _done = c;
    void finish(JSAny? _) {
      if (!c.isCompleted) c.complete();
    }

    u['onend'] = finish.toJS;
    u['onerror'] = finish.toJS;
    (synth as JSObject).callMethod<JSAny?>('speak'.toJS, u);
    // حدّ أقصى للانتظار حتى لا يتعلق التطبيق إن لم يصل حدث النهاية
    await c.future.timeout(Duration(milliseconds: 4000 + text.length * 120), onTimeout: () {});
  } catch (_) {}
}

void nativeStop() {
  try {
    final synth = globalContext['speechSynthesis'];
    if (synth != null) (synth as JSObject).callMethod<JSAny?>('cancel'.toJS);
  } catch (_) {}
  final c = _done;
  if (c != null && !c.isCompleted) c.complete();
  _done = null;
}


/// التذكير اليومي غير متاح هنا
Future<String?> scheduleDailyReminder(int hour, int minute, String title, String body) async => 'unsupported';
Future<void> cancelDailyReminder() async {}

/// في المتصفح: مشاركة أو تنزيل الملف
Future<String?> saveOrShare(Uint8List bytes, String name, String mime) async {
  try {
    await Share.shareXFiles([XFile.fromData(bytes, name: name, mimeType: mime)]);
    return null;
  } catch (e) {
    return 'تعذّر حفظ الملف: $e';
  }
}
