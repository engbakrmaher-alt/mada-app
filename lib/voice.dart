import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'platform/native_stub.dart'
    if (dart.library.io) 'platform/native_io.dart'
    if (dart.library.js_interop) 'platform/native_web.dart';

/// النطق (يقرا الإنجليزي بصوت عالي) والمايك (يحوّل كلامك لنص).
class Voice {
  Voice._();
  static final Voice I = Voice._();

  // تُنشأ عند أول استخدام فقط (ولا تُستخدم إطلاقًا على ويندوز)
  late final FlutterTts _tts = FlutterTts();
  bool _ttsReady = false;

  late final SpeechToText _stt = SpeechToText();
  bool? _sttOk;
  void Function()? _onStop;

  // سرعة النطق: الموبايل بيعتبر 0.5 عادي، والمتصفح والكمبيوتر بيعتبروا 1.0 عادي
  bool get _mobile =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  double _speed = 1.0;
  String _accent = 'en-US';
  double get _normalRate => (_mobile ? 0.48 : 0.95) * _speed;
  double get _slowRate => (_mobile ? 0.32 : 0.6) * _speed;

  /// معامل السرعة الحالي (1.0 = عادي)
  double get speedFactor => _speed;

  /// يُستدعى من الإعدادات: سرعة النطق واللهجة (أمريكية أو بريطانية)
  void configure({double speed = 1.0, String accent = 'en-US'}) {
    _speed = speed.clamp(0.5, 1.6).toDouble();
    if (accent != _accent) {
      _accent = accent;
      _ttsReady = false;
    }
  }

  /// هل المايك مدعوم على هذا الجهاز؟ (معطّل على ويندوز لأنه يسبب إغلاق التطبيق)
  bool get micSupported => !isWindowsDesktop;

  Future<void> say(String text, {bool slow = false}) async {
    if (text.trim().isEmpty) return;
    if (useNativeVoice) {
      await nativeSay(text, _speed, slow, _accent);
      return;
    }
    try {
      if (!_ttsReady) {
        await _tts.setLanguage(_accent);
        await _tts.awaitSpeakCompletion(true);
        _ttsReady = true;
      }
      await _tts.setSpeechRate(slow ? _slowRate : _normalRate);
      await _tts.setPitch(pitch);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  /// نبرة سُهيل (من متجر النقاط)
  double pitch = 1.0;

  /// نطق بسرعة ونبرة محدّدتين (للإملاء المتدرّج ومختبر التنغيم)
  Future<void> sayWith(String text, {double rate = 1.0, double tone = 1.0}) async {
    if (text.trim().isEmpty) return;
    if (useNativeVoice) {
      await nativeSay(text, (_speed * rate).clamp(0.4, 2.0).toDouble(), false, _accent);
      return;
    }
    try {
      if (!_ttsReady) {
        await _tts.setLanguage(_accent);
        await _tts.awaitSpeakCompletion(true);
        _ttsReady = true;
      }
      await _tts.setSpeechRate((_normalRate * rate).clamp(0.1, _mobile ? 1.0 : 2.0).toDouble());
      await _tts.setPitch(tone.clamp(0.5, 2.0).toDouble());
      await _tts.stop();
      await _tts.speak(text);
      await _tts.setPitch(pitch);
    } catch (_) {}
  }

  /// نطق بلهجة محدّدة (en-US / en-GB / en-AU / en-IN) ثم العودة للهجة المختارة
  Future<void> sayAccent(String text, String accent) async {
    if (text.trim().isEmpty) return;
    if (useNativeVoice) {
      await nativeSay(text, _speed, false, accent);
      return;
    }
    try {
      await _tts.setLanguage(accent);
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(_normalRate);
      await _tts.setPitch(pitch);
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
    _ttsReady = false; // يعيد اللهجة الأصلية في النطق التالي
  }

  bool _stopDialogue = false;

  /// نطق حوار بأسطر «Name: text»، ولكل شخصية نبرة مختلفة
  Future<void> sayDialogue(String text, {double rate = 1.0}) async {
    _stopDialogue = false;
    final tones = <String, double>{};
    const pal = [1.0, 1.35, 0.8, 1.18, 0.92];
    for (final raw in text.split('\n')) {
      if (_stopDialogue) break;
      final line = raw.trim();
      if (line.isEmpty) continue;
      final m = RegExp(r'^([A-Z][A-Za-z .]{0,20}):\s*(.+)$').firstMatch(line);
      if (m == null) {
        await sayWith(line, rate: rate);
      } else {
        final tone = tones.putIfAbsent(m.group(1)!, () => pal[tones.length % pal.length]);
        await sayWith(m.group(2)!, rate: rate, tone: tone);
      }
      await Future.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> stopSpeaking() async {
    _stopDialogue = true;
    if (useNativeVoice) {
      nativeStop();
      return;
    }
    try {
      await _tts.stop();
    } catch (_) {}
  }

  bool get listening => !isWindowsDesktop && _stt.isListening;

  /// يرجّع false لو المايك مش متاح على الجهاز ده.
  Future<bool> listen({
    required void Function(String text, bool isFinal) onText,
    required void Function() onStop,
    Duration? listenFor,
    Duration? pauseFor,
    String locale = 'en_US',
  }) async {
    _onStop = onStop;
    if (isWindowsDesktop) return false;
    try {
      _sttOk ??= await _stt.initialize(
        onStatus: (s) {
          if (s == 'done' || s == 'notListening') _onStop?.call();
        },
        onError: (_) => _onStop?.call(),
      );
    } catch (_) {
      _sttOk = false;
    }
    if (_sttOk != true) return false;
    await stopSpeaking();
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult r) => onText(r.recognizedWords, r.finalResult),
        localeId: locale,
        listenFor: listenFor,
        pauseFor: pauseFor,
      );
    } catch (_) {
      return false;
    }
    return true;
  }

  Future<void> stopListening() async {
    if (isWindowsDesktop) return;
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
