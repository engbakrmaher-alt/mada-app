import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

/// 🎬 فيديو تعريفي بالتطبيق (≈٥٧ ثانية): يعمل تلقائيًا بلا صوت ويتكرّر.
/// يتوقف حين يكون القسم مخفيًا، ويظهر الغلاف الثابت إن أُطفئت الحركة.
class IntroVideo extends StatefulWidget {
  const IntroVideo({super.key});
  @override
  State<IntroVideo> createState() => _IntroVideoState();
}

class _IntroVideoState extends State<IntroVideo> {
  VideoPlayerController? c;
  bool ready = false, failed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final v = VideoPlayerController.asset('assets/videos/intro.mp4', videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
    c = v;
    try {
      await v.initialize();
      await v.setVolume(0);
      await v.setLooping(true);
      if (!mounted) return;
      setState(() => ready = true);
      _sync();
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _sync() {
    final v = c;
    if (v == null || !ready || !mounted) return;
    final anim = AppScope.read(context).settings.animArt;
    final visible = TickerMode.of(context);
    if (anim && visible) {
      if (!v.value.isPlaying) v.play();
    } else if (v.value.isPlaying) {
      v.pause();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void dispose() {
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context); // لإعادة المزامنة عند تغيير إعداد الحركة
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    final v = c;
    return Semantics(
      label: tr('فيديو تعريفي بتطبيق مدى'),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: const [BoxShadow(color: Color(0x40FF7AB6), blurRadius: 22, offset: Offset(0, 10))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(21),
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/images/intro_poster.jpg', fit: BoxFit.cover),
              if (ready && !failed && v != null)
                GestureDetector(
                  onTap: () => setState(() => v.value.isPlaying ? v.pause() : v.play()),
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(width: v.value.size.width, height: v.value.size.height, child: VideoPlayer(v)),
                  ),
                ),
              if (ready && v != null)
                PositionedDirectional(
                  bottom: 0,
                  start: 0,
                  end: 0,
                  child: VideoProgressIndicator(v,
                      allowScrubbing: false,
                      padding: EdgeInsets.zero,
                      colors: VideoProgressColors(playedColor: MC.coral, bufferedColor: Colors.white24, backgroundColor: Colors.white24)),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
