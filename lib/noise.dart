import 'package:audioplayers/audioplayers.dart';

// =====================================================================
// 🔊 ضجيج الخلفية لتمارين «الاستماع وسط الضوضاء» (صوت كافيه مكرّر)
// =====================================================================
class NoiseBox {
  NoiseBox._();
  static final NoiseBox I = NoiseBox._();

  AudioPlayer? _p;
  bool on = false;

  Future<void> start(double volume) async {
    try {
      _p ??= AudioPlayer();
      await _p!.setAudioContext(AudioContext(
        android: const AudioContextAndroid(audioFocus: AndroidAudioFocus.none, contentType: AndroidContentType.music, usageType: AndroidUsageType.media),
        iOS: AudioContextIOS(category: AVAudioSessionCategory.playback, options: const {AVAudioSessionOptions.mixWithOthers}),
      ));
      await _p!.setReleaseMode(ReleaseMode.loop);
      await _p!.setVolume(volume.clamp(0.0, 1.0));
      if (!on) await _p!.play(AssetSource('sounds/noise_cafe.wav'));
      on = true;
    } catch (_) {
      on = false;
    }
  }

  Future<void> volume(double v) async {
    try {
      await _p?.setVolume(v.clamp(0.0, 1.0));
    } catch (_) {}
  }

  Future<void> stop() async {
    on = false;
    try {
      await _p?.stop();
    } catch (_) {}
  }
}
