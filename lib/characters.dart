import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'character_art.dart';

import 'theme.dart';

// =====================================================================
// ✨ شخصيتا «مدى» المرسومتان (طبقات SVG في character_art.dart):
//   سُهيل: النجمة الذهبية المرشدة
//   رحّال: الطفل المستكشف بالهودي والجينز
// كل جزء (العينان، الفم، الذراع، الرأس) طبقة تحرّكها Flutter وحدها:
// طفو، ميل، رمش، نظرات، تنفّس، نقل وزن، تلويح، وتحريك الفم مع الكلام.
// =====================================================================

class Img {
  static const star = 'assets/images/star.png';
  static const boy = 'assets/images/boy_face.jpg';
  static const boyFull = 'assets/images/boy_full.jpg';
  static const welcome = 'assets/images/welcome_bg.jpg';
  static const homeBanner = 'assets/images/banner_home.jpg';
  static const speak = 'assets/images/card_speak.jpg';
  static const writing = 'assets/images/card_writing.jpg';
  static const listen = 'assets/images/card_listen.jpg';
  static const pronounce = 'assets/images/card_pronounce.jpg';
  static const grammar = 'assets/images/card_grammar.jpg';
  static const vocab = 'assets/images/card_vocab.jpg';
  static const dictionary = 'assets/images/card_dictionary.jpg';
  static const reading = 'assets/images/card_reading.jpg';
  static const stories = 'assets/images/card_stories.jpg';
  static const ielts = 'assets/images/card_ielts.jpg';
  static const placement = 'assets/images/card_placement.jpg';
  static const account = 'assets/images/card_account.jpg';
  static const growth = 'assets/images/card_growth.jpg';
  static const leaf = 'assets/images/card_quote_leaf.jpg';
  // صور الأقسام الجديدة (تتحرك تلقائيًا بحركة كاميرا وبريق)
  static const sJourney = 'assets/images/sec_journey.jpg';
  static const sDayPlan = 'assets/images/sec_dayplan.jpg';
  static const sCerts = 'assets/images/sec_certs.jpg';
  static const sGrammar = 'assets/images/sec_grammar2.jpg';
  static const sReading = 'assets/images/sec_reading2.jpg';
  static const sSounds = 'assets/images/sec_sounds.jpg';
  static const sPodcast = 'assets/images/sec_podcast.jpg';
  static const sLabs = 'assets/images/sec_labs.jpg';
  static const sTheater = 'assets/images/sec_theater.jpg';
  static const sCall = 'assets/images/sec_call.jpg';
  static const sHandwrite = 'assets/images/sec_handwrite.jpg';
  static const sFunPark = 'assets/images/sec_funpark.jpg';
  static const sCharacters = 'assets/images/sec_characters.jpg';
  static const sExplorer = 'assets/images/sec_explorer.jpg';
  static const sProgress = 'assets/images/sec_progress.jpg';
  static const sInsights = 'assets/images/sec_insights.jpg';
  static const sKids = 'assets/images/sec_kids.jpg';
  static const sIeltsPlan = 'assets/images/sec_ieltsplan.jpg';
  static const sCareers = 'assets/images/sec_careers.jpg';
  static const sIntegrated = 'assets/images/sec_integrated.jpg'; // designed by Freepik
  static const sCommunity = 'assets/images/sec_community.jpg';
  static const sCalendar = 'assets/images/sec_calendar.jpg';
  static const sExamSim = 'assets/images/sec_examsim.jpg';
  static const sWorld3d = 'assets/images/sec_world3d.jpg';
  static const sWorld = 'assets/images/sec_world.jpg';
  static const sLens = 'assets/images/sec_lens.jpg';
  static const sEvents = 'assets/images/sec_events.jpg';
  static const sNotes = 'assets/images/sec_notes.jpg';
  static const sGames = 'assets/images/sec_games.jpg';
}

double _wave(double secs, double period) => 0.5 - 0.5 * math.cos(2 * math.pi * secs / period);

mixin _Clock<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  double get secs => clock.value * 60;

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------------- أدوات الحركة
/// يدوّر/يكبّر طبقة حول نقطة محدّدة بإحداثيات الرسمة (viewBox) بعد ضربها في k.
Widget _pivot(Widget child, {required double px, required double py, required double k, double angle = 0, double sx = 1, double sy = 1, double dx = 0, double dy = 0}) {
  final m = Matrix4.translationValues(px * k + dx, py * k + dy, 0)
    ..multiply(Matrix4.rotationZ(angle))
    ..multiply(Matrix4.diagonal3Values(sx, sy, 1))
    ..multiply(Matrix4.translationValues(-px * k, -py * k, 0));
  return Transform(transform: m, child: child);
}

Widget _layer(String svg, double w, double h) => SvgPicture.string(svg, width: w, height: h, fit: BoxFit.fill);

/// تسارع وتباطؤ ناعم بين 0 و1
double _ease(double x) => 0.5 - 0.5 * math.cos(math.pi * x.clamp(0, 1));

// ---------------------------------------------------------------- سُهيل (النجمة الذهبية)
/// سُهيل: نجمة ذهبية مرسومة تطفو وتميل وترمش وتتكلّم. arm بالدرجات يحدّد اتجاه الميل.
class Sohail extends StatefulWidget {
  final double size;
  final double arm;
  final bool talking;
  const Sohail({super.key, this.size = 120, this.arm = -35, this.talking = false});
  @override
  State<Sohail> createState() => _SohailState();
}

class _SohailState extends State<Sohail> with SingleTickerProviderStateMixin, _Clock<Sohail> {
  @override
  Widget build(BuildContext context) => RepaintBoundary(child: KeepColors(child: _build(context)));

  Widget _build(BuildContext context) {
    final s = widget.size;
    final k = s / 220;
    return AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final t = secs;
        final bob = -(_wave(t, 3.6)) * s * 0.055;
        final tilt = (widget.arm / 900) + 0.07 * math.sin(t * 2 * math.pi / 3.6);
        final glow = 0.35 + 0.4 * _wave(t, 3.0);
        final bl = (t % 4.2) / 4.2;
        final blink = bl > 0.9 && bl < 0.98 ? (1 - math.sin((bl - 0.9) / 0.08 * math.pi)).clamp(0.08, 1).toDouble() : 1.0;
        final talk = widget.talking ? (0.2 + 0.8 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 3.1)).abs()) : 0.0;
        final squash = widget.talking ? 1 + 0.025 * math.sin(t * 2 * math.pi * 3.1) : 1.0;
        return SizedBox(
          width: s,
          height: s,
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Container(
              width: s * 0.8,
              height: s * 0.8,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(color: const Color(0xFFFFE066).withValues(alpha: glow * 0.8), blurRadius: s * 0.4, spreadRadius: s * 0.02),
              ]),
            ),
            for (var i = 0; i < 4; i++) _spark(s, t, i),
            Transform.translate(
              offset: Offset(0, bob),
              child: _pivot(
                px: 110, py: 116, k: k, angle: tilt, sx: 2 - squash, sy: squash,
                SizedBox(
                  width: s,
                  height: s,
                  child: Stack(children: [
                    _layer(Art.sohailBody, s, s),
                    if (talk > 0)
                      _pivot(px: 110, py: 130, k: k, sy: talk, _layer(Art.sohailOpen, s, s))
                    else
                      _layer(Art.sohailSmile, s, s),
                    _pivot(px: 110, py: 116, k: k, sy: blink, _layer(Art.sohailEyes, s, s)),
                  ]),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _spark(double s, double t, int k) {
    final ph = ((t / 2.4) + k * 0.25) % 1.0;
    final ang = k * 1.6 + 0.7;
    final r = s * 0.46;
    final op = math.sin(ph * math.pi);
    return Transform.translate(
      offset: Offset(math.cos(ang) * r, math.sin(ang) * r),
      child: Transform.rotate(
        angle: ph * math.pi / 2,
        child: Opacity(
          opacity: op.clamp(0, 1).toDouble(),
          child: Icon(Icons.auto_awesome, size: s * (0.08 + 0.05 * op), color: k.isEven ? Colors.white : const Color(0xFFFFE066)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- رحّال (الكاجوال)
/// رحّال: طفل مستكشف بهودي وجينز. يتنفّس وينقل وزنه ويلوّح ويرمش وينظر حوله ويتكلّم.
/// الأحجام الصغيرة (أقل من 90) تعرض لقطة قريبة للوجه والكتفين.
class Rahhal extends StatefulWidget {
  final double size;
  final bool talking;
  final bool showStar;
  final bool? portrait;
  const Rahhal({super.key, this.size = 120, this.talking = false, this.showStar = true, this.portrait});
  @override
  State<Rahhal> createState() => _RahhalState();
}

class _RahhalState extends State<Rahhal> with SingleTickerProviderStateMixin, _Clock<Rahhal> {
  double _gaze(double t) {
    final c = (t % 7.0) / 7.0;
    if (c < 0.35) return 0;
    if (c < 0.42) return 1.8 * _ease((c - 0.35) / 0.07);
    if (c < 0.60) return 1.8;
    if (c < 0.68) return 1.8 - 3.2 * _ease((c - 0.60) / 0.08);
    if (c < 0.85) return -1.4;
    if (c < 0.92) return -1.4 + 1.4 * _ease((c - 0.85) / 0.07);
    return 0;
  }

  Widget _figure(double w, double h, double t, {double swayAmp = 1.2}) {
    final k = w / 220;
    final sway = (swayAmp * math.pi / 180) * math.sin(2 * math.pi * t / 4.0);
    final tilt = (2.6 * math.pi / 180) * math.sin(2 * math.pi * t / 5.0 + 1.0);
    // تلويح: رشقات تلويح ثم راحة، كالإنسان الحقيقي
    final wc = (t % 6.0) / 6.0;
    final waving = wc < 0.55 ? math.sin(2 * math.pi * t / 1.0) : 0.25 * math.sin(2 * math.pi * t / 3.0);
    final fore = (20 * math.pi / 180) * waving;
    final bl = (t % 4.6) / 4.6;
    final blink = bl > 0.92 && bl < 0.965;
    final talk = widget.talking ? (0.15 + 0.85 * (0.5 + 0.5 * math.sin(t * 2 * math.pi * 2.7)) * (0.6 + 0.4 * math.sin(t * 2 * math.pi * 0.9)).abs()) : 0.0;
    final breath = 1 + 0.012 * math.sin(2 * math.pi * t / 3.6);
    final head = SizedBox(
      width: w,
      height: h,
      child: Stack(children: [
        _layer(Art.rahhalHead, w, h),
        Transform.translate(offset: Offset(_gaze(t) * 0.92 * k, 0), child: _layer(Art.rahhalIris, w, h)),
        _layer(Art.rahhalFace, w, h),
        if (blink) _layer(Art.rahhalLids, w, h),
        if (talk > 0) _pivot(px: 110, py: 93.3, k: k, sy: talk, _layer(Art.rahhalMouth, w, h)),
      ]),
    );
    return _pivot(
      px: 110, py: 330, k: k, angle: sway,
      SizedBox(
        width: w,
        height: h,
        child: Stack(children: [
          _pivot(px: 110, py: 214, k: k, sy: breath, _layer(Art.rahhalBody, w, h)),
          _pivot(px: 168, py: 103.4, k: k, angle: fore, _layer(Art.rahhalFore, w, h)),
          _pivot(px: 110, py: 112, k: k, angle: tilt, head),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: KeepColors(child: _build(context)));

  Widget _build(BuildContext context) {
    final s = widget.size;
    final portrait = widget.portrait ?? s < 90;
    return AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final t = secs;
        final Widget fig;
        if (portrait) {
          // لقطة قريبة: نكبّر الرسمة ونقصّ الرأس والكتفين
          final k = s / 150;
          final w = 220 * k, h = 340 * k;
          fig = ClipOval(
            child: Container(
              width: s,
              height: s,
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFD1E8), Color(0xFFCDE7FF)])),
              child: OverflowBox(
                maxWidth: w,
                maxHeight: h,
                alignment: Alignment.topLeft,
                child: Transform.translate(offset: Offset(-(110 * k - s / 2), -12 * k), child: _figure(w, h, t, swayAmp: 0.3)),
              ),
            ),
          );
        } else {
          final h = s, w = h * 220 / 340;
          fig = SizedBox(width: w, height: h, child: _figure(w, h, t));
        }
        return Stack(clipBehavior: Clip.none, children: [
          fig,
          if (widget.showStar)
            PositionedDirectional(
              end: -s * 0.18,
              top: -s * 0.1,
              child: Sohail(size: s * 0.42, arm: -40),
            ),
        ]);
      },
    );
  }
}

// ---------------------------------------------------------------- الحوار
class Line {
  final String who; // sohail | rahhal
  final String text;
  final double arm;
  final String target;
  const Line(this.who, this.text, {this.arm = -30, this.target = ''});
}

/// يكتب الجمل حرفًا حرفًا ويتنقل بينها تلقائيًا.
class Dialogue extends StatefulWidget {
  final List<Line> lines;
  final Widget Function(BuildContext context, Line line, String typed, bool talking, int index) builder;
  const Dialogue({super.key, required this.lines, required this.builder});
  @override
  State<Dialogue> createState() => _DialogueState();
}

class _DialogueState extends State<Dialogue> {
  int i = 0, n = 0, hold = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(milliseconds: 45), (_) {
      if (!mounted) return;
      final len = widget.lines[i].text.length;
      setState(() {
        if (n < len) {
          n++;
        } else if (hold < 60) {
          hold++;
        } else {
          i = (i + 1) % widget.lines.length;
          n = 0;
          hold = 0;
        }
      });
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final line = widget.lines[i];
    return widget.builder(context, line, line.text.substring(0, n), n < line.text.length, i);
  }
}

/// فقاعة الكلام
class SpeechBubble extends StatelessWidget {
  final String text;
  final String? who;
  final int count, index;
  final bool dark;
  const SpeechBubble({super.key, required this.text, this.who, this.count = 0, this.index = 0, this.dark = false});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: 0.1) : Colors.white,
          border: dark ? Border.all(color: Colors.white.withValues(alpha: 0.18)) : null,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(20),
            bottomLeft: Radius.circular(6),
          ),
          boxShadow: dark ? null : const [BoxShadow(color: Color(0x240B1424), blurRadius: 30, offset: Offset(0, 12))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (who != null)
            Text(who == 'sohail' ? 'سُهيل' : 'رحّال',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: who == 'sohail' ? (dark ? MC.goldLight : MC.goldDeep) : (dark ? MC.rim : MC.teal))),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Text(text,
                style: TextStyle(
                    fontSize: 14, height: 1.6, fontWeight: FontWeight.w500, color: dark ? Colors.white : MC.ink)),
          ),
          if (count > 1) ...[
            const SizedBox(height: 6),
            Row(children: [
              for (var k = 0; k < count; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsetsDirectional.only(end: 5),
                  width: k == index ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: k == index ? (dark ? MC.goldLight : MC.teal) : (dark ? Colors.white30 : const Color(0xFFD5DBE3)),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ]),
          ],
        ]),
      );
}
