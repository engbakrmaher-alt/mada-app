import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// =====================================================================
// 🧊 محرّك ثلاثي الأبعاد صغير مكتوب بـ Flutter فقط (يعمل على كل الأجهزة):
// مجسّمات من أشكال أساسية، إضاءة وظلال، تدوير بالإصبع، تكبير، ولمس الأجزاء.
// =====================================================================

class V3 {
  final double x, y, z;
  const V3(this.x, this.y, this.z);
  static const zero = V3(0, 0, 0);
  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  V3 mul(V3 s) => V3(x * s.x, y * s.y, z * s.z);
  double dot(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cross(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(x * x + y * y + z * z);
  V3 get unit {
    final l = length;
    return l == 0 ? this : V3(x / l, y / l, z / l);
  }

  V3 rotX(double a) {
    final c = math.cos(a), s = math.sin(a);
    return V3(x, y * c - z * s, y * s + z * c);
  }

  V3 rotY(double a) {
    final c = math.cos(a), s = math.sin(a);
    return V3(x * c + z * s, y, -x * s + z * c);
  }

  V3 rotZ(double a) {
    final c = math.cos(a), s = math.sin(a);
    return V3(x * c - y * s, x * s + y * c, z);
  }
}

class Tri {
  final int a, b, c;
  final Color color;
  final bool glow; // لا يتأثر بالظل (مصباح، شمس، شاشة)
  const Tri(this.a, this.b, this.c, this.color, {this.glow = false});
}

class Mesh {
  final List<V3> v;
  final List<Tri> t;
  const Mesh(this.v, this.t);

  Mesh transform({V3 move = V3.zero, double rx = 0, double ry = 0, double rz = 0, V3 scale = const V3(1, 1, 1)}) => Mesh(
        [for (final p in v) p.mul(scale).rotX(rx).rotY(ry).rotZ(rz) + move],
        t,
      );

  Mesh recolor(Color c, {bool glow = false}) => Mesh(v, [for (final x in t) Tri(x.a, x.b, x.c, c, glow: glow)]);

  static Mesh merge(List<Mesh> ms) {
    final v = <V3>[], t = <Tri>[];
    for (final m in ms) {
      final o = v.length;
      v.addAll(m.v);
      for (final x in m.t) {
        t.add(Tri(x.a + o, x.b + o, x.c + o, x.color, glow: x.glow));
      }
    }
    return Mesh(v, t);
  }
}

// ------------------------------------------------------------------ أشكال أساسية
Mesh box(double w, double h, double d, Color c, {V3 at = V3.zero, bool glow = false}) {
  final x = w / 2, y = h / 2, z = d / 2;
  final v = [
    V3(-x, -y, -z), V3(x, -y, -z), V3(x, y, -z), V3(-x, y, -z),
    V3(-x, -y, z), V3(x, -y, z), V3(x, y, z), V3(-x, y, z),
  ].map((p) => p + at).toList();
  const f = [
    [0, 2, 1], [0, 3, 2], // خلف
    [4, 5, 6], [4, 6, 7], // أمام
    [0, 1, 5], [0, 5, 4], // أسفل
    [3, 7, 6], [3, 6, 2], // أعلى
    [0, 4, 7], [0, 7, 3], // يسار
    [1, 2, 6], [1, 6, 5], // يمين
  ];
  return Mesh(v, [for (final q in f) Tri(q[0], q[1], q[2], c, glow: glow)]);
}

Mesh sphere(double r, Color c, {V3 at = V3.zero, int seg = 12, int rings = 8, V3 scale = const V3(1, 1, 1), bool glow = false}) {
  final v = <V3>[], t = <Tri>[];
  for (var i = 0; i <= rings; i++) {
    final th = math.pi * i / rings;
    for (var j = 0; j < seg; j++) {
      final ph = 2 * math.pi * j / seg;
      v.add(V3(r * math.sin(th) * math.cos(ph), r * math.cos(th), r * math.sin(th) * math.sin(ph)).mul(scale) + at);
    }
  }
  for (var i = 0; i < rings; i++) {
    for (var j = 0; j < seg; j++) {
      final a = i * seg + j, b = i * seg + (j + 1) % seg, cc = (i + 1) * seg + j, d = (i + 1) * seg + (j + 1) % seg;
      if (i > 0) t.add(Tri(a, b, cc, c, glow: glow));
      if (i < rings - 1) t.add(Tri(b, d, cc, c, glow: glow));
    }
  }
  return Mesh(v, t);
}

Mesh cylinder(double r, double h, Color c, {V3 at = V3.zero, int seg = 12, double r2 = -1, bool caps = true, bool glow = false}) {
  final top = r2 < 0 ? r : r2;
  final v = <V3>[], t = <Tri>[];
  for (var j = 0; j < seg; j++) {
    final a = 2 * math.pi * j / seg;
    v.add(V3(r * math.cos(a), -h / 2, r * math.sin(a)) + at);
    v.add(V3(top * math.cos(a), h / 2, top * math.sin(a)) + at);
  }
  for (var j = 0; j < seg; j++) {
    final a = j * 2, b = ((j + 1) % seg) * 2;
    t.add(Tri(a, b, a + 1, c, glow: glow));
    t.add(Tri(b, b + 1, a + 1, c, glow: glow));
  }
  if (caps) {
    final bc = v.length, tc = v.length + 1;
    v.add(V3(0, -h / 2, 0) + at);
    v.add(V3(0, h / 2, 0) + at);
    for (var j = 0; j < seg; j++) {
      final a = j * 2, b = ((j + 1) % seg) * 2;
      t.add(Tri(bc, b, a, c, glow: glow));
      if (top > 0) t.add(Tri(tc, a + 1, b + 1, c, glow: glow));
    }
  }
  return Mesh(v, t);
}

Mesh cone(double r, double h, Color c, {V3 at = V3.zero, int seg = 12, bool glow = false}) => cylinder(r, h, c, at: at, seg: seg, r2: 0, glow: glow);

/// حلقة مسطّحة (حلقات زحل، سجادة دائرية)
Mesh ring(double r1, double r2, Color c, {V3 at = V3.zero, int seg = 28}) {
  final v = <V3>[], t = <Tri>[];
  for (var j = 0; j < seg; j++) {
    final a = 2 * math.pi * j / seg;
    v.add(V3(r1 * math.cos(a), 0, r1 * math.sin(a)) + at);
    v.add(V3(r2 * math.cos(a), 0, r2 * math.sin(a)) + at);
  }
  for (var j = 0; j < seg; j++) {
    final a = j * 2, b = ((j + 1) % seg) * 2;
    t.add(Tri(a, b, a + 1, c));
    t.add(Tri(b, b + 1, a + 1, c));
    t.add(Tri(a, a + 1, b, c));
    t.add(Tri(b, a + 1, b + 1, c));
  }
  return Mesh(v, t);
}

// ------------------------------------------------------------------ المشهد
/// وضع الجزء في لحظة ما: إزاحة، دوران حول Y، تكبير
typedef Pose = (V3 move, double ry, double scale);

class Part3 {
  final String id, en, ar;
  final Mesh mesh;
  final V3 pos;
  final double ry;
  final Pose Function(double t)? anim;
  /// مجسّم يتغيّر مع الزمن (تلويح الذراع، فتح الفم، الرمش)
  final Mesh Function(double t)? meshAt;
  final bool pickable;
  const Part3(this.id, this.mesh, {this.en = '', this.ar = '', this.pos = V3.zero, this.ry = 0, this.anim, this.meshAt, this.pickable = true});
}

/// رمز أو كلمة تطفو في الفضاء الثلاثي (يُرسم دائمًا مواجهًا للكاميرا)
class Billboard {
  final String id, emoji, label;
  final V3 pos;
  final double size;
  final double Function(double t)? bob;
  const Billboard(this.id, this.emoji, this.pos, {this.label = '', this.size = 1, this.bob});
}

class Scene3 {
  final List<Part3> parts;
  final List<Billboard> boards;
  final List<Color> sky;
  final Color? ground;
  final double groundR;
  final double camDist, camHeight;
  const Scene3(this.parts, {this.boards = const [], this.sky = const [Color(0xFFE8E0FF), Color(0xFFFFE6F2)], this.ground, this.groundR = 6, this.camDist = 9, this.camHeight = 1});
}

class _Proj {
  final Path path;
  final Color color;
  final double depth;
  final int part;
  final List<Offset> pts;
  _Proj(this.path, this.color, this.depth, this.part, this.pts);
}

class _BProj {
  final Billboard b;
  final Offset at;
  final double size, depth;
  _BProj(this.b, this.at, this.size, this.depth);
}

/// عارض ثلاثي الأبعاد: اسحب للتدوير، وقرّب بإصبعين، والمس جزءًا لتعرف اسمه
class Viewer3D extends StatefulWidget {
  final Scene3 scene;
  final void Function(String id)? onTap;
  final Set<String> highlight;
  final bool autoRotate, transparent;
  final double height;
  final double initialYaw, initialPitch;
  final ValueNotifier<double>? talk; // ٠..١ لتحريك الفم أثناء الكلام
  const Viewer3D({
    super.key,
    required this.scene,
    this.onTap,
    this.highlight = const {},
    this.autoRotate = true,
    this.transparent = false,
    this.height = 360,
    this.initialYaw = 0.5,
    this.initialPitch = 0.32,
    this.talk,
  });
  @override
  State<Viewer3D> createState() => _Viewer3DState();
}

class _Viewer3DState extends State<Viewer3D> with SingleTickerProviderStateMixin {
  late Ticker ticker;
  double t = 0, yaw = 0.5, pitch = 0.32, zoom = 1, _z0 = 1, _idle = 0;
  List<_Proj> last = [];
  List<_BProj> lastB = [];

  @override
  void initState() {
    super.initState();
    yaw = widget.initialYaw;
    pitch = widget.initialPitch;
    Duration prev = Duration.zero;
    ticker = createTicker((d) {
      final dt = (d - prev).inMicroseconds / 1e6;
      prev = d;
      setState(() {
        t += dt;
        _idle += dt;
        if (widget.autoRotate && _idle > 2.5) yaw += dt * 0.18;
      });
    })
      ..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  String? _pick(Offset p) {
    for (final b in lastB.reversed) {
      if ((b.at - p).distance < b.size * 0.6) return b.b.id;
    }
    for (final q in last.reversed) {
      if (q.part >= 0 && _inTri(p, q.pts[0], q.pts[1], q.pts[2])) return widget.scene.parts[q.part].pickable ? widget.scene.parts[q.part].id : null;
    }
    return null;
  }

  static bool _inTri(Offset p, Offset a, Offset b, Offset c) {
    double s(Offset p1, Offset p2, Offset p3) => (p1.dx - p3.dx) * (p2.dy - p3.dy) - (p2.dx - p3.dx) * (p1.dy - p3.dy);
    final d1 = s(p, a, b), d2 = s(p, b, c), d3 = s(p, c, a);
    final neg = d1 < 0 || d2 < 0 || d3 < 0, pos = d1 > 0 || d2 > 0 || d3 > 0;
    return !(neg && pos);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: widget.height,
        child: GestureDetector(
          onScaleStart: (_) {
            _z0 = zoom;
            _idle = 0;
          },
          onScaleUpdate: (d) => setState(() {
            _idle = 0;
            if (d.pointerCount > 1) {
              zoom = (_z0 * d.scale).clamp(0.6, 2.4);
            } else {
              yaw -= d.focalPointDelta.dx / 140;
              pitch = (pitch + d.focalPointDelta.dy / 220).clamp(-0.15, 1.2);
            }
          }),
          onTapUp: (d) {
            final id = _pick(d.localPosition);
            if (id != null) widget.onTap?.call(id);
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.transparent ? 0 : 28),
            child: CustomPaint(
              painter: _Painter(this),
              size: Size.infinite,
            ),
          ),
        ),
      );
}

class _Painter extends CustomPainter {
  final _Viewer3DState s;
  _Painter(this.s);
  static final light = const V3(-0.45, 0.85, -0.55).unit;

  @override
  void paint(Canvas canvas, Size size) {
    final sc = s.widget.scene;
    final rect = Offset.zero & size;
    if (!s.widget.transparent) {
      canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: sc.sky).createShader(rect));
      // نجوم/فقاعات ضوء خلفية
      final bp = Paint()..color = Colors.white.withValues(alpha: 0.35);
      for (var k = 0; k < 14; k++) {
        final x = ((k * 0.137 + s.t * 0.01 * (k % 3 + 1)) % 1) * size.width;
        final y = ((k * 0.291) % 0.6) * size.height;
        canvas.drawCircle(Offset(x, y), 1.5 + (k % 3) + math.sin(s.t * 2 + k).abs() * 1.5, bp);
      }
    }
    final f = size.shortestSide * 1.25 * s.zoom;
    final cx = size.width / 2, cy = size.height * 0.56;
    final dist = sc.camDist;
    V3 toCam(V3 p) => (p - V3(0, sc.camHeight, 0)).rotY(-s.yaw).rotX(s.pitch) + V3(0, 0, dist);
    Offset proj(V3 c) => Offset(cx + c.x * f / c.z, cy - c.y * f / c.z);

    // الأرضية: قرص بظل ناعم
    if (sc.ground != null) {
      final g = <Offset>[];
      for (var j = 0; j < 40; j++) {
        final a = 2 * math.pi * j / 40;
        final c = toCam(V3(sc.groundR * math.cos(a), 0, sc.groundR * math.sin(a)));
        if (c.z > 0.1) g.add(proj(c));
      }
      if (g.length > 2) {
        final path = Path()..addPolygon(g, true);
        final b = path.getBounds();
        canvas.drawPath(path, Paint()..shader = RadialGradient(colors: [sc.ground!, Color.lerp(sc.ground!, Colors.black, 0.18)!]).createShader(b));
        canvas.drawPath(path, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = Colors.white.withValues(alpha: 0.5));
      }
    }

    final out = <_Proj>[];
    final hl = s.widget.highlight;
    for (final (pi, part) in sc.parts.indexed) {
      final pose = part.anim?.call(s.t) ?? (V3.zero, 0.0, 1.0);
      final mesh = part.meshAt?.call(s.t) ?? part.mesh;
      final ws = [for (final v in mesh.v) (v * pose.$3).rotY(part.ry + pose.$2) + part.pos + pose.$1];
      // ظل تحت الجزء
      if (sc.ground != null && part.pickable) {
        var minY = double.infinity, sx = 0.0, sz = 0.0, rad = 0.0;
        for (final w in ws) {
          minY = math.min(minY, w.y);
          sx += w.x;
          sz += w.z;
        }
        sx /= ws.length;
        sz /= ws.length;
        for (final w in ws) {
          rad = math.max(rad, math.sqrt((w.x - sx) * (w.x - sx) + (w.z - sz) * (w.z - sz)));
        }
        if (minY < 0.35) {
          final c1 = toCam(V3(sx - rad * 0.8, 0.002, sz)), c2 = toCam(V3(sx + rad * 0.8, 0.002, sz)), c3 = toCam(V3(sx, 0.002, sz - rad * 0.8)), c4 = toCam(V3(sx, 0.002, sz + rad * 0.8));
          if (c1.z > 0.1 && c2.z > 0.1 && c3.z > 0.1 && c4.z > 0.1) {
            final pts = [proj(c1), proj(c3), proj(c2), proj(c4)];
            final r = Rect.fromPoints(Offset(pts.map((e) => e.dx).reduce(math.min), pts.map((e) => e.dy).reduce(math.min)),
                Offset(pts.map((e) => e.dx).reduce(math.max), pts.map((e) => e.dy).reduce(math.max)));
            canvas.drawOval(r, Paint()
              ..color = Colors.black.withValues(alpha: 0.13)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
          }
        }
      }
      final cs = [for (final w in ws) toCam(w)];
      for (final tri in mesh.t) {
        final a = cs[tri.a], b = cs[tri.b], c = cs[tri.c];
        if (a.z < 0.2 || b.z < 0.2 || c.z < 0.2) continue;
        // لا نحذف الأوجه الخلفية (ترتيب الرسم من البعيد للقريب يغطيها)،
        // ونوجّه العمودي نحو الكاميرا ليصحّ حساب الإضاءة
        final n = (b - a).cross(c - a);
        var wn = (ws[tri.b] - ws[tri.a]).cross(ws[tri.c] - ws[tri.a]).unit;
        if (n.dot(a) > 0) wn = wn * -1;
        var col = tri.color;
        if (!tri.glow) {
          final lit = 0.55 + 0.55 * math.max(0, wn.dot(light)) + 0.12 * math.max(0, -wn.z);
          col = Color.fromARGB(255, (col.r * 255 * lit).clamp(0, 255).round(), (col.g * 255 * lit).clamp(0, 255).round(), (col.b * 255 * lit).clamp(0, 255).round());
        }
        if (hl.contains(part.id)) col = Color.lerp(col, const Color(0xFFFFD54F), 0.45 + 0.25 * math.sin(s.t * 6))!;
        final pa = proj(a), pb = proj(b), pc = proj(c);
        out.add(_Proj(Path()..addPolygon([pa, pb, pc], true), col, (a.z + b.z + c.z) / 3, pi, [pa, pb, pc]));
      }
    }
    out.sort((x, y) => y.depth.compareTo(x.depth));
    final fill = Paint()..isAntiAlias = true;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..isAntiAlias = true;
    for (final q in out) {
      fill.color = q.color;
      edge.color = q.color;
      canvas.drawPath(q.path, fill);
      canvas.drawPath(q.path, edge);
    }
    s.last = out;

    // اللوحات الطافية
    final bs = <_BProj>[];
    for (final b in sc.boards) {
      final c = toCam(b.pos + V3(0, b.bob?.call(s.t) ?? 0, 0));
      if (c.z < 0.3) continue;
      bs.add(_BProj(b, proj(c), b.size * f / c.z * 0.55, c.z));
    }
    bs.sort((x, y) => y.depth.compareTo(x.depth));
    for (final b in bs) {
      final hlB = hl.contains(b.b.id);
      if (hlB) {
        canvas.drawCircle(b.at, b.size * 0.75, Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      }
      final tp = TextPainter(text: TextSpan(text: b.b.emoji, style: TextStyle(fontSize: b.size)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, b.at - Offset(tp.width / 2, tp.height / 2));
      if (b.b.label.isNotEmpty) {
        final lp = TextPainter(
          text: TextSpan(text: b.b.label, style: TextStyle(fontSize: (b.size * 0.3).clamp(10, 18), fontWeight: FontWeight.w900, color: const Color(0xFF2A2340))),
          textDirection: TextDirection.ltr,
        )..layout();
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: b.at + Offset(0, b.size * 0.62), width: lp.width + 14, height: lp.height + 6), const Radius.circular(10));
        canvas.drawRRect(r, Paint()..color = Colors.white.withValues(alpha: 0.9));
        lp.paint(canvas, r.center - Offset(lp.width / 2, lp.height / 2));
      }
    }
    s.lastB = bs;
  }

  @override
  bool shouldRepaint(covariant _Painter o) => true;
}
