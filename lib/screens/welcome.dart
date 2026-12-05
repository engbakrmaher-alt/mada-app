import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brand.dart';
import '../characters.dart';
import '../theme.dart';
import '../widgets.dart';

/// أول شاشة يراها المستخدم الجديد.
class WelcomeScreen extends StatelessWidget {
  final VoidCallback onPlacement, onManual;
  const WelcomeScreen({super.key, required this.onPlacement, required this.onManual});

  static const lines = [
    Line('sohail', 'مرحبًا! أنا سُهيل، نجمك المرشد في هذه الرحلة.', arm: -60),
    Line('rahhal', 'وأنا رحّال! سنكتشف العالم معًا بالإنجليزية.', arm: -30),
    Line('sohail', 'ابدأ باختبار قصير، لنعرف مستواك معًا.', arm: 60),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MC.night,
        body: Stack(children: [
          // صورة القمة والشروق تملأ الشاشة
          Positioned.fill(child: KeepColors(child: Image.asset(Img.welcome, fit: BoxFit.cover, alignment: Alignment.topCenter))),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, 0.3, 0.55, 1],
                  colors: [
                    MC.night.withValues(alpha: 0.55),
                    Colors.transparent,
                    MC.night.withValues(alpha: 0.75),
                    MC.night,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: c.maxHeight - 40),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(children: [
                            Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: MC.night.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: MC.gold.withValues(alpha: 0.5)),
                              ),
                              alignment: Alignment.center,
                              child: const Tx('معلّمك الشخصي للإنجليزية',
                                  style: TextStyle(color: MC.goldLight, fontSize: 12, letterSpacing: 0.5)),
                            ),
                            const SizedBox(height: 18),
                            const Wordmark(size: 96),
                            Text('MADA',
                                textAlign: TextAlign.center,
                                style: display(14, weight: FontWeight.w300, color: MC.goldLight).copyWith(letterSpacing: 10)),
                          ]),
                          const SizedBox(height: 150),
                          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Text(Brand.tagline, textAlign: TextAlign.center, style: display(25, color: Colors.white, height: 1.4)),
                            const SizedBox(height: 8),
                            const Tx('محادثة وكتابة واستماع، قواعد ومفردات، قاموس وترجمة فورية، بشرح عربي واضح.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFFD0DAE6), fontSize: 15, height: 1.6)),
                            const SizedBox(height: 18),
                            Dialogue(
                              lines: lines,
                              builder: (context, line, typed, talking, i) => Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                  Rahhal(size: 140, portrait: false, talking: talking && line.who == 'rahhal', showStar: false),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 22),
                                      child: Directionality(
                                        textDirection: TextDirection.rtl,
                                        child: SpeechBubble(text: typed, who: line.who, count: lines.length, index: i, dark: true),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 54),
                                    child: Sohail(size: 72, arm: line.arm, talking: talking && line.who == 'sohail'),
                                  ),
                                ]),
                              ),
                            ),
                            const SizedBox(height: 20),
                            GradientButton(
                              label: 'اكتشف مستواك في خمس دقائق',
                              gradient: MG.gold,
                              textColor: MC.night,
                              height: 58,
                              onPressed: onPlacement,
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: onManual,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                backgroundColor: Colors.white.withValues(alpha: 0.06),
                                side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                                minimumSize: const Size(double.infinity, 52),
                              ),
                              child: const Tx('أعرف مستواي، سأختاره بنفسي'),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      );
}

/// الأفق: شمس ذهبية تشرق فوق البحر، وانعكاسها، ونجوم تلمع.
class Horizon extends StatefulWidget {
  const Horizon({super.key});
  @override
  State<Horizon> createState() => _HorizonState();
}

class _HorizonState extends State<Horizon> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: c, builder: (context, _) => CustomPaint(painter: _HorizonPainter(c.value)));
}

class _HorizonPainter extends CustomPainter {
  final double t;
  _HorizonPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const hy = 140.0;
    final center = Offset(cx, hy);

    canvas.drawCircle(
      center,
      170,
      Paint()
        ..shader = RadialGradient(colors: [MC.goldLight.withValues(alpha: 0.45), MC.goldLight.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: 170)),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawArc(Rect.fromCircle(center: center, radius: 118), math.pi, math.pi, false,
        ring..color = MC.gold.withValues(alpha: 0.18));
    canvas.drawArc(Rect.fromCircle(center: center, radius: 92), math.pi, math.pi, false,
        ring..color = MC.gold.withValues(alpha: 0.3));

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, hy));
    final sunR = 60 + 2 * math.sin(2 * math.pi * t);
    canvas.drawCircle(
      center,
      sunR,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFBE3B0), Color(0xFFE09A4E)],
        ).createShader(Rect.fromCircle(center: center, radius: sunR)),
    );
    canvas.restore();

    canvas.drawRect(
      Rect.fromLTWH(0, hy, size.width, 110),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [MC.sea.withValues(alpha: 0.5), MC.night.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, hy, size.width, 110)),
    );
    canvas.drawLine(
      Offset(16, hy),
      Offset(size.width - 16, hy),
      Paint()
        ..color = MC.goldLight.withValues(alpha: 0.8)
        ..strokeWidth = 1.2,
    );
    final refl = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    for (final r in [(12.0, 65.0, 0.35), (23.0, 37.0, 0.22), (33.0, 17.0, 0.14)]) {
      final shimmer = 0.75 + 0.25 * math.sin(2 * math.pi * (t + r.$1 / 40));
      canvas.drawLine(Offset(cx - r.$2, hy + r.$1), Offset(cx + r.$2, hy + r.$1),
          refl..color = MC.goldLight.withValues(alpha: r.$3 * shimmer));
    }

    final stars = [(0.12, 0.18, 1.6), (0.84, 0.1, 1.2), (0.9, 0.42, 1.8), (0.06, 0.5, 1.2), (0.7, 0.24, 1.0), (0.3, 0.06, 1.1)];
    for (var k = 0; k < stars.length; k++) {
      final s = stars[k];
      final a = 0.3 + 0.7 * (0.5 + 0.5 * math.sin(2 * math.pi * (t + k / stars.length)));
      canvas.drawCircle(Offset(s.$1 * size.width, s.$2 * size.height), s.$3,
          Paint()..color = (k.isEven ? Colors.white : MC.goldLight).withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(_HorizonPainter old) => old.t != t;
}
