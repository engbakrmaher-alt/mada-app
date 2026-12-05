import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../characters.dart';
import '../state.dart';
import '../theme.dart';
import '../voice.dart';
import '../widgets.dart';
import 'stories.dart';

// =====================================================================
// 🎬 سينما القصص: القصة تُعرض كفيلم كرتوني قصير.
// كل جملة «لقطة»: خلفية متحركة بحركة كاميرا، والشخصيات تدخل المشهد
// وتتكلم، والراوي يقرأ بصوت مسموع، والترجمة تظهر كلمة كلمة.
// =====================================================================

class _Shot {
  final String text;
  final String speaker; // narrator | rahhal | sohail
  final int scene; // يحدد زاوية الكاميرا
  _Shot(this.text, this.speaker, this.scene);
}

List<_Shot> _shotsOf(Map story) {
  final paras = ((story['paragraphs'] as List?) ?? []).map((e) => '$e').toList();
  final out = <_Shot>[];
  final split = RegExp(r'(?<=[.!?]["”]?)\s+(?=["“A-Z])');
  for (final (pi, p) in paras.indexed) {
    for (final sRaw in p.split(split)) {
      final s = sRaw.trim();
      if (s.isEmpty) continue;
      final low = s.toLowerCase();
      final quoted = s.contains('"') || s.contains('“');
      String who = 'narrator';
      if (quoted && (low.contains('star') || low.contains('sohail') || low.contains('suhail'))) {
        who = 'sohail';
      } else if (quoted) {
        who = 'rahhal';
      }
      out.add(_Shot(s, who, pi));
    }
  }
  return out;
}

class StoryCinemaScreen extends StatefulWidget {
  final Map<String, dynamic> story;
  final VoidCallback? onRead;
  const StoryCinemaScreen({super.key, required this.story, this.onRead});
  @override
  State<StoryCinemaScreen> createState() => _StoryCinemaScreenState();
}

class _StoryCinemaScreenState extends State<StoryCinemaScreen> with SingleTickerProviderStateMixin {
  late final List<_Shot> shots = _shotsOf(widget.story);
  late final AnimationController cam = AnimationController(vsync: this, duration: const Duration(seconds: 9))..forward();
  int i = -1; // -1 = شارة البداية
  bool playing = false, slow = false, subs = true, ended = false;
  int word = 0;
  int _run = 0;
  Timer? _words;

  @override
  void dispose() {
    _run++;
    _words?.cancel();
    cam.dispose();
    Voice.I.stopSpeaking();
    super.dispose();
  }

  List<String> get _vocab => ((widget.story['vocab'] as List?) ?? []).whereType<Map>().map((v) => '${v['en']}'.toLowerCase()).toList();

  Future<void> _play() async {
    final my = ++_run;
    setState(() {
      playing = true;
      ended = false;
      if (i < 0) i = -1;
    });
    // شارة البداية
    if (i < 0) {
      await Future.delayed(const Duration(milliseconds: 2400));
      if (my != _run || !mounted) return;
      i = 0;
    }
    while (i < shots.length) {
      if (my != _run || !mounted) return;
      final shot = shots[i];
      final n = shot.text.split(RegExp(r'\s+')).length;
      setState(() => word = 0);
      cam
        ..reset()
        ..forward();
      // تقدير زمن كل كلمة لإبراز الترجمة كلمة كلمة
      final perWord = Duration(milliseconds: ((slow ? 560 : 380) / Voice.I.speedFactor).round());
      _words?.cancel();
      _words = Timer.periodic(perWord, (t) {
        if (!mounted || my != _run) return t.cancel();
        if (word < n - 1) setState(() => word++);
      });
      await Voice.I.say(shot.text, slow: slow);
      _words?.cancel();
      if (my != _run || !mounted) return;
      setState(() => word = n);
      await Future.delayed(const Duration(milliseconds: 550));
      if (my != _run || !mounted) return;
      if (i < shots.length - 1) {
        setState(() => i++);
      } else {
        break;
      }
    }
    if (my == _run && mounted) {
      setState(() {
        playing = false;
        ended = true;
      });
      AppScope.read(context).addXp(5);
    }
  }

  void _pause() {
    _run++;
    _words?.cancel();
    Voice.I.stopSpeaking();
    setState(() => playing = false);
  }

  void _jump(int to) {
    final was = playing;
    _pause();
    setState(() {
      i = to.clamp(0, shots.length - 1).toInt();
      ended = false;
      word = 0;
    });
    cam
      ..reset()
      ..forward();
    if (was) _play();
  }

  @override
  Widget build(BuildContext context) {
    final title = '${widget.story['title'] ?? ''}';
    final titleAr = '${widget.story['title_ar'] ?? ''}';
    final cat = '${widget.story['category'] ?? 'adventure'}';
    final shot = i >= 0 && i < shots.length ? shots[i] : null;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Scaffold(
      backgroundColor: const Color(0xFF05091A),
      body: SafeArea(
        child: Column(children: [
          // الشريط العلوي
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Row(children: [
              IconButton(tooltip: 'رجوع', 
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, textDirection: TextDirection.ltr, style: enText(16, color: Colors.white, weight: FontWeight.w700)),
                  Text(titleAr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: MC.rim, fontSize: 12)),
                ]),
              ),
              IconButton(
                tooltip: 'الترجمة النصية',
                onPressed: () => setState(() => subs = !subs),
                icon: Icon(subs ? Icons.closed_caption_rounded : Icons.closed_caption_off_rounded, color: Colors.white),
              ),
            ]),
          ),
          // الشاشة
          Expanded(
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 40 : 10, vertical: 8),
                child: AspectRatio(
                  aspectRatio: wide ? 16 / 9 : 9 / 13,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(fit: StackFit.expand, children: [
                      // الخلفية مع حركة الكاميرا (تكبير وتحريك بطيء)
                      AnimatedBuilder(
                        animation: cam,
                        builder: (context, child) {
                          final t = Curves.easeInOut.transform(cam.value);
                          final sc = (shot?.scene ?? 0) % 3;
                          final scale = 1.08 + 0.14 * t;
                          final dx = [-0.04, 0.05, 0.0][sc] * t;
                          final dy = [0.0, -0.03, 0.04][sc] * t;
                          return Transform.scale(
                            scale: scale,
                            child: FractionalTranslation(translation: Offset(dx, dy), child: child),
                          );
                        },
                        child: StoryCover(category: cat),
                      ),
                      // تظليل سينمائي
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x33000000), Color(0x00000000), Color(0xCC05091A)],
                            stops: [0, 0.45, 1],
                          ),
                        ),
                      ),
                      // الشخصيات على المسرح
                      _stage(shot),
                      // شارة البداية
                      AnimatedOpacity(
                        opacity: i < 0 ? 1 : 0,
                        duration: const Duration(milliseconds: 600),
                        child: IgnorePointer(
                          ignoring: i >= 0,
                          child: Container(
                            color: const Color(0xAA05091A),
                            alignment: Alignment.center,
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Sohail(size: 90, talking: true),
                              const SizedBox(height: 12),
                              Text(title,
                                  textDirection: TextDirection.ltr,
                                  textAlign: TextAlign.center,
                                  style: enText(30, color: Colors.white, weight: FontWeight.w700)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
                                child: Text(titleAr, textAlign: TextAlign.center, style: const TextStyle(color: MC.goldLight)),
                              ),
                              const SizedBox(height: 18),
                              if (!playing)
                                GestureDetector(
                                  onTap: _play,
                                  child: Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: MG.royal,
                                      boxShadow: [BoxShadow(color: MC.teal.withValues(alpha: 0.6), blurRadius: 30)],
                                    ),
                                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 46),
                                  ),
                                ),
                            ]),
                          ),
                        ),
                      ),
                      // الترجمة النصية
                      if (shot != null && subs)
                        Positioned(
                          left: 14,
                          right: 14,
                          bottom: 14,
                          child: _subtitle(shot),
                        ),
                      // شارة النهاية
                      if (ended) _endCard(),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          // شريط التقدّم: قطعة لكل لقطة
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(children: [
                for (var k = 0; k < shots.length; k++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _jump(k),
                      child: Container(
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: k < i || (k == i && word > 0) || ended ? MC.sea : Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
          // أزرار التحكم
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _ctl(Icons.speed_rounded, slow ? 'بطيء' : 'عادي', () => setState(() => slow = !slow), on: slow),
                const SizedBox(width: 14),
                _ctl(Icons.skip_previous_rounded, null, () => _jump((i < 0 ? 0 : i) - 1)),
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: playing ? _pause : _play,
                  child: Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: MG.royal,
                      boxShadow: [BoxShadow(color: MC.teal.withValues(alpha: 0.55), blurRadius: 24)],
                    ),
                    child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: Colors.white, size: 38),
                  ),
                ),
                const SizedBox(width: 14),
                _ctl(Icons.skip_next_rounded, null, () => _jump((i < 0 ? 0 : i) + 1)),
                const SizedBox(width: 14),
                _ctl(Icons.menu_book_rounded, 'اقرأ', () {
                  _pause();
                  if (widget.onRead != null) {
                    widget.onRead!();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                }),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _ctl(IconData icon, String? label, VoidCallback onTap, {bool on = false}) => InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: label == null ? 10 : 12, vertical: 10),
          decoration: BoxDecoration(
            color: on ? MC.teal.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: Colors.white, size: 24),
            if (label != null) ...[
              const SizedBox(width: 4),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
            ],
          ]),
        ),
      );

  /// المسرح: رحّال يدخل من اليمين، وسُهيل يطفو؛ المتكلم يتقدّم ويكبر.
  Widget _stage(_Shot? shot) => LayoutBuilder(builder: (context, c) {
        final h = c.maxHeight;
        final who = shot?.speaker ?? 'narrator';
        final talking = playing && shot != null && word < shot.text.split(' ').length;
        final boyIn = shot != null && (who == 'rahhal' || shot.scene.isEven || who == 'narrator');
        final starIn = shot != null && (who == 'sohail' || shot.scene > 0 || widget.story['category'] == 'adventure');
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            right: boyIn ? c.maxWidth * 0.06 : -h * 0.4,
            bottom: h * (subs ? 0.24 : 0.08),
            child: AnimatedScale(
              scale: who == 'rahhal' ? 1.12 : 0.92,
              duration: const Duration(milliseconds: 400),
              child: Rahhal(size: h * 0.26, talking: talking && who == 'rahhal', showStar: false),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            left: starIn ? c.maxWidth * 0.08 : -h * 0.4,
            top: h * (who == 'sohail' ? 0.18 : 0.1),
            child: AnimatedScale(
              scale: who == 'sohail' ? 1.2 : 0.85,
              duration: const Duration(milliseconds: 400),
              child: Sohail(size: h * 0.24, arm: who == 'sohail' ? -50 : -20, talking: talking && who == 'sohail'),
            ),
          ),
          // فقاعة الكلام فوق المتكلم
          if (shot != null && who != 'narrator' && talking)
            Positioned(
              top: h * 0.08,
              right: who == 'rahhal' ? c.maxWidth * 0.08 : null,
              left: who == 'sohail' ? c.maxWidth * 0.08 + h * 0.26 : null,
              child: const _TalkDots(),
            ),
        ]);
      });

  Widget _subtitle(_Shot shot) {
    final words = shot.text.split(RegExp(r'\s+'));
    final vocab = _vocab;
    final hits = [
      for (final v in ((widget.story['vocab'] as List?) ?? []).whereType<Map>())
        if (shot.text.toLowerCase().contains('${v['en']}'.toLowerCase())) v
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (shot.speaker != 'narrator')
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(color: MC.gold, borderRadius: BorderRadius.circular(99)),
          child: Text(shot.speaker == 'sohail' ? 'سُهيل' : 'رحّال',
              style: const TextStyle(color: MC.night, fontSize: 11.5, fontWeight: FontWeight.w800)),
        ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xCC05091A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text.rich(
            TextSpan(children: [
              for (final (k, w) in words.indexed)
                TextSpan(
                  text: k == words.length - 1 ? w : '$w ',
                  style: TextStyle(
                    color: k < word
                        ? Colors.white
                        : (k == word ? MC.goldLight : Colors.white.withValues(alpha: 0.45)),
                    fontWeight: vocab.any((v) => w.toLowerCase().contains(v)) ? FontWeight.w800 : FontWeight.w500,
                    decoration: vocab.any((v) => w.toLowerCase().contains(v)) ? TextDecoration.underline : null,
                    decorationColor: MC.goldLight,
                  ),
                ),
            ]),
            textAlign: TextAlign.center,
            style: enText(17, color: Colors.white, height: 1.45),
          ),
        ),
      ),
      if (hits.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(spacing: 6, alignment: WrapAlignment.center, children: [
            for (final v in hits)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: MC.teal.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(99)),
                child: Text('${v['en']} = ${v['ar']}', style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
          ]),
        ),
    ]);
  }

  Widget _endCard() => Container(
        color: const Color(0xDD05091A),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Rahhal(size: 96, talking: true),
          const SizedBox(height: 14),
          Tx('النهاية', style: display(28, color: Colors.white)),
          const Tx('+5 نقاط · أحسنت المشاهدة!', style: TextStyle(color: MC.goldLight)),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: MC.teal),
              onPressed: () {
                setState(() => i = -1);
                _play();
              },
              icon: const Icon(Icons.replay_rounded),
              label: const Tx('شاهد مرة أخرى'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: MC.gold, foregroundColor: MC.night),
              onPressed: () {
                if (widget.onRead != null) {
                  widget.onRead!();
                } else {
                  Navigator.of(context).maybePop();
                }
              },
              icon: const Icon(Icons.quiz_rounded),
              label: const Tx('اقرأ واختبر فهمك'),
            ),
          ]),
        ]),
      );
}

/// نقاط «يتكلم…» متحركة
class _TalkDots extends StatefulWidget {
  const _TalkDots();
  @override
  State<_TalkDots> createState() => _TalkDotsState();
}

class _TalkDotsState extends State<_TalkDots> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
            for (var k = 0; k < 3; k++)
              Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: MC.deep.withValues(alpha: 0.3 + 0.7 * (0.5 + 0.5 * math.sin((c.value - k / 3) * 2 * math.pi))),
                  shape: BoxShape.circle,
                ),
              ),
          ]),
        ),
      );
}
