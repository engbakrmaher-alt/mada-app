import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'characters.dart';
import 'state.dart';
import 'vector_art.dart';

// =====================================================================
// 🎞️ صور الأقسام المتحركة
// كل صورة مقسومة إلى خلفية ثابتة وطبقات (الشمس، المظلة، الحبال…) تتحرك فوقها.
// الطبقات مقصوصة من الصورة الأصلية نفسها (assets/art)، فيبقى الشكل كما هو تمامًا.
// الإحداثيات كلها بإحداثيات الصورة الأصلية بالبكسل.
// =====================================================================

const _tau = 2 * math.pi;
double _s(double t, double period, [double phase = 0]) => math.sin(_tau * t / period + phase);
double _ease(double t, double period, [double phase = 0]) => 0.5 - 0.5 * math.cos(_tau * t / period + phase); // 0 → 1 → 0

/// حركة طبقة في لحظة t (بالثواني): إزاحة، دوران حول نقطة، وتكبير
class Pose {
  final double dx, dy, angle, scale, sx; // sx: تكبير أفقي فقط (رفرفة الأجنحة…)
  const Pose({this.dx = 0, this.dy = 0, this.angle = 0, this.scale = 1, this.sx = 1});
}

/// نقرات نقّار الخشب: دفعات سريعة كل ٣ ثوانٍ
double _peck(double t) => (t % 3) < 1.2 ? math.max(0, math.sin(_tau * t / 0.4)) : 0.0;

class ArtLayer {
  final String asset;
  final double x, y, w, h; // موضع الطبقة في الصورة
  final double px, py; // نقطة الارتكاز (للدوران والتكبير)
  final Pose Function(double t) pose;
  const ArtLayer(this.asset, this.x, this.y, this.w, this.h, this.px, this.py, this.pose);
}

class ArtSpec {
  final double w, h;
  final String bg;
  final List<ArtLayer> layers;
  final void Function(Canvas c, double t)? under; // رسم خلف الطبقات (توهّج…)
  final void Function(Canvas c, double t)? over; // رسم فوق الطبقات (كتب طائرة، براعم…)
  final Alignment focus; // الجزء الأهم في الصورة عند قصّها
  const ArtSpec(this.w, this.h, this.bg, this.layers, {this.under, this.over, this.focus = Alignment.center});
}

const _a = 'assets/art/';

final Map<String, ArtSpec> artSpecs = {
  // ١- مسارات التعلّم: الشمس تتوهّج وتتمايل أشعتها وترتفع قليلًا
  Img.homeBanner: ArtSpec(800, 1066, '${_a}home_bg.jpg', [
    ArtLayer('${_a}home_sun.png', 601, 342, 160, 155, 680, 428,
        (t) => Pose(angle: 0.16 * _s(t, 6), scale: 1 + 0.07 * _s(t, 3), dy: -8 * _ease(t, 6))),
  ], under: (c, t) => _glow(c, const Offset(680, 428), 120 + 14 * _s(t, 3), const Color(0xFFFFE08A), 0.35 + 0.15 * _s(t, 3))),

  // ٢- استوديو المحادثة: المظلّي يهبط ويتمايل مع الهواء
  Img.speak: ArtSpec(640, 640, '${_a}speak_bg.jpg', [
    ArtLayer('${_a}speak_chute.png', 276, 0, 346, 430, 450, 0,
        (t) => Pose(angle: 0.05 * _s(t, 4), dy: 4 + 18 * _ease(t, 6), dx: 6 * _s(t, 12))),
  ]),

  // ٣- أكاديمية القواعد: الحبال الثلاثة تتحرك قبل أن تلتفّ معًا
  Img.grammar: ArtSpec(640, 640, '${_a}gram_bg.jpg', [
    ArtLayer('${_a}gram_gold.png', 99, 327, 255, 268, 338, 334, (t) => Pose(angle: 0.06 * _s(t, 4, 4.2))),
    ArtLayer('${_a}gram_green.png', 83, 265, 243, 69, 322, 298, (t) => Pose(angle: 0.06 * _s(t, 4, 2.1))),
    ArtLayer('${_a}gram_blue.png', 213, 141, 151, 155, 362, 290, (t) => Pose(angle: 0.07 * _s(t, 4))),
  ]),

  // ٤- مركز المفردات: مصباح الكتب يتوهّج ويتمايل، وكتب صغيرة تطير وتنفتح
  Img.vocab: ArtSpec(640, 640, '${_a}vocab_bg.jpg', [
    ArtLayer('${_a}vocab_books.png', 54, 0, 539, 574, 320, 572,
        (t) => Pose(angle: 0.035 * _s(t, 4), scale: 1 + 0.03 * _s(t, 2))),
  ], under: (c, t) => _glow(c, const Offset(320, 250), 300, const Color(0xFFFFE9A8), 0.35 + 0.25 * _s(t, 2)), over: _flyingBooks),

  // ٥- المراجعة الذكية: الأوراق تتمايل وتتنفّس، وبراعم جديدة تنبت على الساق
  Img.leaf: ArtSpec(640, 810, '${_a}leaf_bg.jpg', [
    ArtLayer('${_a}leaf_cluster.png', 139, 47, 372, 584, 320, 628,
        (t) => Pose(angle: 0.04 * _s(t, 6), scale: 1 + 0.03 * _s(t, 3))),
  ], over: _sprouts),

  // ٦- مكتبة القراءة: الولد يتسلّق الحبل صعودًا ونزولًا
  Img.stories: ArtSpec(640, 640, '${_a}stories_bg.jpg', [
    ArtLayer('${_a}stories_boy.png', 193, 303, 265, 258, 318, 310,
        (t) => Pose(dy: -22 * _ease(t, 4), angle: 0.03 * _s(t, 2))),
  ]),

  // ٧- الألعاب والتحديات: البذرة والنبتة والزهرة تكبر وتصغر وتزدهر
  Img.growth: ArtSpec(640, 640, '${_a}grow_bg.jpg', [
    ArtLayer('${_a}grow_seed.png', 135, 247, 67, 98, 152, 343, (t) => Pose(angle: 0.08 * _s(t, 3), scale: 1.03 + 0.03 * _s(t, 3))),
    ArtLayer('${_a}grow_sprout.png', 246, 122, 146, 223, 318, 343, (t) => Pose(scale: 1.04 + 0.05 * _s(t, 4, 1), angle: 0.03 * _s(t, 6))),
    ArtLayer('${_a}grow_flower.png', 397, 80, 141, 265, 472, 343, (t) => Pose(scale: 1.04 + 0.05 * _s(t, 4, 3), angle: 0.03 * _s(t, 6, 2))),
  ]),

  // ٨- الإنجليزية المهنية: الرجل يصعد ويهبط، ونقطة مضيئة تسير على الطريق إلى الكأس
  Img.account: ArtSpec(1000, 625, '${_a}acc_bg.jpg', [
    ArtLayer('${_a}acc_man.png', 125, 225, 117, 400, 183, 625, (t) => Pose(dy: 14 * _ease(t, 4), scale: 1 + 0.015 * _s(t, 4))),
  ], over: _pathDot, focus: const Alignment(-0.55, 0)),

  // استوديو الكتابة: القلم يمحو «IM» ذهابًا وإيابًا، وفتات الممحاة يتطاير
  Img.writing: ArtSpec(640, 640, '${_a}write_bg.jpg', [
    ArtLayer('${_a}write_pencil.png', 299, 368, 62, 272, 330, 900, (t) => Pose(angle: 0.06 * _s(t, 1), dy: -6 * _ease(t, 1))),
  ], over: _crumbs),

  // مختبر الاستماع: الرجل يركض داخل العجلة، والنجمة تلمع وتدور
  Img.listen: ArtSpec(640, 640, '${_a}listen_bg.jpg', [
    ArtLayer('${_a}listen_man.png', 215, 239, 234, 251, 330, 400, (t) => Pose(dy: -7 * _s(t, 1).abs(), angle: 0.035 * _s(t, 1))),
    ArtLayer('${_a}listen_star.png', 507, 140, 86, 87, 550, 183, (t) => Pose(angle: 0.35 * _s(t, 4), scale: 1 + 0.14 * _s(t, 2))),
  ], under: (c, t) => _glow(c, const Offset(550, 183), 70 + 8 * _s(t, 2), const Color(0xFFFFC067), 0.45)),

  // تقييم النطق: نقّار الخشب ينقر الشجرة
  Img.pronounce: ArtSpec(640, 640, '${_a}pron_bg.jpg', [
    ArtLayer('${_a}pron_bird.png', 135, 347, 95, 150, 205, 420, (t) => Pose(angle: 0.18 * _peck(t), dx: 3 * _peck(t))),
  ]),

  // مختبر سُهيل: الفراشة ترفرف وتطير، والمصباح يتوهّج
  Img.reading: ArtSpec(640, 640, '${_a}studio_bg.jpg', [
    ArtLayer('${_a}studio_bfly.png', 138, 289, 86, 86, 181, 332,
        (t) => Pose(sx: 0.45 + 0.55 * math.cos(_tau * t / 0.6).abs(), dx: 14 * _s(t, 6), dy: 10 * _s(t, 3), angle: 0.1 * _s(t, 6))),
  ], under: (c, t) => _glow(c, const Offset(285, 262), 70 + 10 * _s(t, 2), const Color(0xFFFFE38A), 0.5 + 0.25 * _s(t, 2))),

  // الآيلتس: الباب المفتوح في الكتاب يشعّ، وبريق يتطاير منه
  Img.ielts: ArtSpec(640, 640, 'assets/images/card_ielts.jpg', const [],
      under: (c, t) => _glow(c, const Offset(232, 430), 150 + 18 * _s(t, 3), const Color(0xFFFFF2B8), 0.55 + 0.2 * _s(t, 3)), over: _doorSparkles),

  // مركز الاختبارات: القدم تخطو الخطوة الأولى
  Img.placement: ArtSpec(640, 640, '${_a}place_bg.jpg', [
    ArtLayer('${_a}place_leg.png', 146, 0, 494, 556, 640, 0, (t) => Pose(dy: -18 + 22 * _ease(t, 2), angle: -0.035 * _ease(t, 2))),
    ArtLayer('${_a}place_text.png', 153, 266, 268, 284, 0, 0, (t) => const Pose()),
  ]),

  // ركن الصغار: الولد يتنفّس ويتمايل ويقفز قفزة صغيرة
  Img.boyFull: ArtSpec(540, 960, '${_a}kids_bg.jpg', [
    ArtLayer('${_a}kids_boy.png', 136, 47, 279, 902, 275, 945,
        (t) => Pose(scale: 1 + 0.012 * _s(t, 3), angle: 0.014 * _s(t, 6), dy: -14 * math.pow(math.max(0, _s(t, 3)), 6).toDouble())),
  ], focus: const Alignment(0, -0.35)),

  // القاموس: اليد تحمل الكتاب والدرج وتطفو، والكتاب يتوهّج
  Img.dictionary: ArtSpec(640, 640, '${_a}dict_bg.jpg', [
    ArtLayer('${_a}dict_book.png', 176, 222, 317, 282, 335, 360, (t) => Pose(dy: 10 * _s(t, 4), angle: 0.02 * _s(t, 6))),
  ], under: (c, t) => _glow(c, const Offset(330, 270), 160 + 12 * _s(t, 4), const Color(0xFFFFF4C8), 0.5)),
};

/// فتات الممحاة يتطاير من قمة القلم
void _crumbs(Canvas c, double t) {
  final rnd = math.Random(3);
  for (var i = 0; i < 14; i++) {
    final ph = rnd.nextDouble(), vx = -40 - rnd.nextDouble() * 90, vy = -30 - rnd.nextDouble() * 50;
    final p = ((t / 1.5) + ph) % 1;
    final x = 320 + vx * p, y = 372 + vy * p + 160 * p * p;
    c.drawCircle(Offset(x, y), 2.2 + 1.5 * (1 - p), Paint()..color = const Color(0xFF3A3A3A).withValues(alpha: (1 - p) * 0.8));
  }
}

/// بريق يخرج من باب الكتاب
void _doorSparkles(Canvas c, double t) {
  for (var i = 0; i < 10; i++) {
    final p = ((t / 2.5) + i / 10) % 1;
    final ang = -math.pi / 2 + (i - 4.5) * 0.28;
    final o = const Offset(232, 420) + Offset(math.cos(ang), math.sin(ang)) * (30 + 170 * p);
    final a = math.sin(p * math.pi);
    final r = 3 + 5 * a;
    final paint = Paint()..color = const Color(0xFFFFD54F).withValues(alpha: a);
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy - r * 2)
        ..lineTo(o.dx + r * 0.6, o.dy)
        ..lineTo(o.dx, o.dy + r * 2)
        ..lineTo(o.dx - r * 0.6, o.dy)
        ..close(),
      paint,
    );
  }
}

void _glow(Canvas c, Offset o, double r, Color col, double a) {
  c.drawCircle(
    o,
    r,
    Paint()
      ..shader = RadialGradient(colors: [col.withValues(alpha: a.clamp(0, 1).toDouble()), col.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: o, radius: r)),
  );
}

/// كتب صغيرة تطير من أعلى المصباح وهي تفتح وتغلق صفحاتها
void _flyingBooks(Canvas c, double t) {
  const starts = [Offset(190, 150), Offset(420, 90), Offset(300, 60), Offset(500, 220)];
  for (var i = 0; i < starts.length; i++) {
    final p = ((t + i * 0.75) % 3) / 3; // 0 → 1 خلال ٣ ثوانٍ
    final pos = starts[i] + Offset(30 * math.sin(p * 6 + i), -150 * p);
    final open = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * 7 + i * 2)); // رفرفة الصفحات
    final alpha = (p < 0.15 ? p / 0.15 : (1 - p) / 0.85).clamp(0.0, 1.0);
    final size = 26.0 * (0.7 + 0.5 * p);
    _openBook(c, pos, size, open, alpha);
  }
}

void _openBook(Canvas c, Offset o, double s, double open, double alpha) {
  final cover = Paint()..color = const Color(0xFFE0662B).withValues(alpha: alpha);
  final page = Paint()..color = const Color(0xFFFFF3D6).withValues(alpha: alpha);
  final line = Paint()
    ..color = const Color(0xFF7A4A2A).withValues(alpha: alpha * 0.8)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;
  for (final side in [-1.0, 1.0]) {
    final w = s * open;
    final pts = [o, o + Offset(side * w, -s * 0.18), o + Offset(side * w, s * 0.62), o + Offset(0, s * 0.78)];
    final path = Path()..addPolygon(pts, true);
    c.drawPath(path.shift(Offset(side * 1.5, 2)), cover);
    c.drawPath(path, page);
    c.drawPath(path, line);
  }
}

/// براعم خضراء صغيرة تنبت على الساق ثم تذبل بلطف
void _sprouts(Canvas c, double t) {
  const spots = [(Offset(320, 600), -1.0, 0.0), (Offset(321, 575), 1.0, 1.3), (Offset(320, 548), -1.0, 2.6)];
  for (final (o, side, ph) in spots) {
    final p = ((t + ph) % 4) / 4;
    final grow = p < 0.6 ? Curves.easeOutBack.transform(p / 0.6) : 1.0;
    final alpha = p < 0.8 ? 1.0 : (1 - p) / 0.2;
    final len = 30 * grow;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(side * (0.9 + 0.1 * math.sin(t * 2 + ph)));
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.5, -len * 0.42, len, 0)
      ..quadraticBezierTo(len * 0.5, len * 0.42, 0, 0);
    c.drawPath(leaf, Paint()..color = const Color(0xFF5DAA3C).withValues(alpha: alpha.clamp(0, 1).toDouble()));
    c.drawLine(Offset.zero, Offset(len * 0.9, 0), Paint()
      ..color = const Color(0xFF2F6B1F).withValues(alpha: alpha.clamp(0, 1).toDouble() * 0.7)
      ..strokeWidth = 1.2);
    c.restore();
  }
}

/// نقطة مضيئة تسير على الطريق المتعرّج حتى الكأس، والكأس يتوهّج
const _path = [Offset(318, 555), Offset(448, 487), Offset(588, 430), Offset(710, 367), Offset(803, 310), Offset(875, 215)];
void _pathDot(Canvas c, double t) {
  _glow(c, const Offset(876, 150), 95 + 10 * _s(t, 2), const Color(0xFFFFC45C), 0.35 + 0.2 * _s(t, 2));
  final p = (t % 4) / 4;
  final segs = _path.length - 1;
  final f = p * segs;
  final i = f.floor().clamp(0, segs - 1);
  final pos = Offset.lerp(_path[i], _path[i + 1], f - i)!;
  _glow(c, pos, 26, const Color(0xFFFFF1C2), 0.9);
  c.drawCircle(pos, 7, Paint()..color = const Color(0xFFFFF8E7));
}

// ------------------------------------------------------------ الويدجت
/// صورة القسم: متحركة إن كان لها طبقات وكانت الحركة مفعّلة، وإلا صورة ثابتة
class SectionArt extends StatefulWidget {
  final String image;
  final BoxFit fit;
  final Alignment alignment;
  const SectionArt(this.image, {super.key, this.fit = BoxFit.cover, this.alignment = Alignment.center});
  @override
  State<SectionArt> createState() => _SectionArtState();
}

class _SectionArtState extends State<SectionArt> with SingleTickerProviderStateMixin {
  AnimationController? _c;

  // دورة كاملة ١٢ ثانية: كل الحركات تتكرر داخلها بلا قفزات
  static const _cycle = 12.0;

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // لوحة مرسومة بالكود (art:اسم)
    if (widget.image.startsWith('art:')) return _vector(context, vscenes[widget.image.substring(4)]);
    final spec = artSpecs[widget.image];
    final on = spec != null && AppScope.of(context).settings.animArt && !MediaQuery.of(context).disableAnimations;
    if (!on) {
      final anim = AppScope.of(context).settings.animArt && !MediaQuery.of(context).disableAnimations;
      // فك الصورة بمقاس البطاقة لا بمقاسها الأصلي: ذاكرة أقل بكثير وفتح أسرع
      final img = Image.asset(widget.image, fit: widget.fit, alignment: widget.alignment, filterQuality: FilterQuality.medium, cacheWidth: 720);
      if (!anim) {
        _c?.stop();
        return img;
      }
      // صورة بلا طبقات حركة: نحرّكها بحركة «كاميرا» ناعمة وبريق يمرّ عليها
      final c = _c ??= AnimationController(vsync: this, duration: const Duration(seconds: 12));
      if (!c.isAnimating) c.repeat();
      return RepaintBoundary(
        child: ClipRect(
          child: AnimatedBuilder(
            animation: c,
            builder: (context, child) {
              final a = c.value * 2 * math.pi;
              return Stack(fit: StackFit.expand, children: [
                Transform.scale(
                  scale: 1.06 + math.sin(a) * 0.04,
                  child: Transform.translate(offset: Offset(math.sin(a) * 6, math.cos(a) * 4), child: child),
                ),
                // بريق قطري يعبر الصورة
                IgnorePointer(
                  child: FractionalTranslation(
                    translation: Offset(-1.5 + (c.value * 2 % 1) * 3, 0),
                    child: Transform.rotate(
                      angle: 0.4,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)]),
                        ),
                      ),
                    ),
                  ),
                ),
                for (var k = 0; k < 4; k++)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Align(
                        alignment: Alignment(math.sin(a * (k + 1) * 0.5 + k) * 0.85, math.cos(a * 0.5 + k * 1.7) * 0.85),
                        child: Opacity(opacity: (0.35 + 0.55 * (math.sin(a * 2 + k) + 1) / 2).clamp(0.0, 1.0), child: const Text('✨', style: TextStyle(fontSize: 14))),
                      ),
                    ),
                  ),
              ]);
            },
            child: img,
          ),
        ),
      );
    }
    final c = _c ??= AnimationController(vsync: this, duration: const Duration(seconds: 12));
    if (!c.isAnimating) c.repeat();
    return RepaintBoundary(
      child: ClipRect(
        child: FittedBox(
          fit: widget.fit,
          alignment: widget.alignment == Alignment.center ? spec.focus : widget.alignment,
          child: SizedBox(
            width: spec.w,
            height: spec.h,
            child: Stack(children: [
              Positioned.fill(child: Image.asset(spec.bg, fit: BoxFit.fill, filterQuality: FilterQuality.medium)),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: c,
                  builder: (context, _) {
                    final t = c.value * _cycle;
                    return Stack(children: [
                      if (spec.under != null) Positioned.fill(child: CustomPaint(painter: _Fx(spec.under!, t))),
                      for (final l in spec.layers) _layer(l, t),
                      if (spec.over != null) Positioned.fill(child: CustomPaint(painter: _Fx(spec.over!, t))),
                    ]);
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _vector(BuildContext context, VScene? sc) {
    if (sc == null) return const ColoredBox(color: Color(0xFFF3EEFF));
    final on = AppScope.of(context).settings.animArt && !MediaQuery.of(context).disableAnimations;
    if (!on) {
      _c?.stop();
      return RepaintBoundary(child: CustomPaint(painter: VectorPainter(sc, 1.5), child: const SizedBox.expand()));
    }
    final c = _c ??= AnimationController(vsync: this, duration: const Duration(seconds: 12));
    if (!c.isAnimating) c.repeat();
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) => CustomPaint(painter: VectorPainter(sc, c.value * _cycle), child: const SizedBox.expand()),
      ),
    );
  }

  Widget _layer(ArtLayer l, double t) {
    final p = l.pose(t);
    // الارتكاز بإحداثيات الطبقة نفسها
    final ox = l.px - l.x, oy = l.py - l.y;
    final m = Matrix4.identity()
      ..translate(p.dx + ox, p.dy + oy)
      ..rotateZ(p.angle)
      ..scale(p.scale * p.sx, p.scale)
      ..translate(-ox, -oy);
    return Positioned(
      left: l.x,
      top: l.y,
      width: l.w,
      height: l.h,
      child: Transform(transform: m, child: Image.asset(l.asset, fit: BoxFit.fill, filterQuality: FilterQuality.medium, gaplessPlayback: true)),
    );
  }
}

class _Fx extends CustomPainter {
  final void Function(Canvas, double) draw;
  final double t;
  _Fx(this.draw, this.t);
  @override
  void paint(Canvas canvas, Size size) => draw(canvas, t);
  @override
  bool shouldRepaint(_Fx o) => o.t != t;
}
