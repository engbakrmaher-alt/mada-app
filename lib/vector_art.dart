import 'dart:math' as math;

import 'package:flutter/material.dart';

// =====================================================================
// 🎨 لوحات متحركة مرسومة بالكود لكل قسم ليس له صورة خاصة.
// لكل قسم لوحة مختلفة: ألوان، ورمز رئيسي بحركته، وزخرفة خاصة (أعمدة،
// مؤشر مستوى، ساعة، تقويم، فقاعات محادثة…)، فلا تتشابه لوحتان.
// تُرسم على لوحة ٤٠٠×٤٠٠ ثم تُكبَّر لتملأ البطاقة.
// =====================================================================

const _tau = 2 * math.pi;
double _s(double t, double p, [double ph = 0]) => math.sin(_tau * t / p + ph);

class VScene {
  final List<Color> bg;
  final IconData? main;
  final Color color;
  final String motion; // bounce | pulse | swing | float | spin | write | none
  final List<IconData> orbit;
  final String decor; // waves | triad | bars | notebook | stairs | calendar | bubbles | rings | confetti | gauge | stopwatch | paper | medal | cuecard | path | sparkles | badge
  final String label;
  final int step; // للمستويات: رقم الدرجة المميّزة
  const VScene(this.bg, this.main, this.color, this.motion, this.decor, {this.orbit = const [], this.label = '', this.step = -1});
}

const _levels = ['Pre-A1', 'A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
const _lvlColors = [
  [Color(0xFFFFF1D6), Color(0xFFFFDCEB), Color(0xFFFF8A65)],
  [Color(0xFFE3F7EE), Color(0xFFFFF3D6), Color(0xFF2EC4A0)],
  [Color(0xFFE2F1FF), Color(0xFFEDE4FF), Color(0xFF4A90E2)],
  [Color(0xFFF1E6FF), Color(0xFFFFE6F1), Color(0xFF9B6BFF)],
  [Color(0xFFFFE8DE), Color(0xFFE6EEFF), Color(0xFFFF6A8A)],
  [Color(0xFFDFF6F9), Color(0xFFFFF0DA), Color(0xFF14A3B8)],
  [Color(0xFFFFF5D1), Color(0xFFF3E3FF), Color(0xFFE0A100)],
];

final Map<String, VScene> vscenes = {
  'sounds': const VScene([Color(0xFFFFE0EF), Color(0xFFE3E8FF)], Icons.record_voice_over_rounded, Color(0xFF9B6BFF), 'pulse', 'waves',
      orbit: [Icons.graphic_eq_rounded, Icons.hearing_rounded, Icons.music_note_rounded]),
  'integrated': const VScene([Color(0xFFE0F7F1), Color(0xFFFFF1D6)], Icons.hub_rounded, Color(0xFF14A3B8), 'pulse', 'triad'),
  'progress': const VScene([Color(0xFFEDE7FF), Color(0xFFFFE3F1)], Icons.trending_up_rounded, Color(0xFFFF5FA8), 'bounce', 'bars'),
  'notes': const VScene([Color(0xFFFFF6D8), Color(0xFFFFE3EC)], Icons.edit_rounded, Color(0xFFFF8A3D), 'write', 'notebook'),
  'reading': const VScene([Color(0xFFE3F4FF), Color(0xFFF0E6FF)], Icons.menu_book_rounded, Color(0xFF4A6CF7), 'float', 'stairs',
      orbit: [Icons.translate_rounded, Icons.lightbulb_rounded, Icons.auto_stories_rounded]),
  'calendar': const VScene([Color(0xFFFFE9E0), Color(0xFFE8F0FF)], null, Color(0xFFFF6A5C), 'none', 'calendar'),
  'community': const VScene([Color(0xFFDDF3FF), Color(0xFFFFE3F0)], Icons.public_rounded, Color(0xFF2E9BEA), 'spin', 'bubbles'),
  'podcast': const VScene([Color(0xFFF3E5FF), Color(0xFFFFE5D6)], Icons.mic_rounded, Color(0xFFB04BE0), 'pulse', 'rings',
      orbit: [Icons.headphones_rounded, Icons.music_note_rounded, Icons.podcasts_rounded]),
  'events': const VScene([Color(0xFFFFF0C9), Color(0xFFFFD9E8)], Icons.celebration_rounded, Color(0xFFFF6A1A), 'swing', 'confetti'),
  'placement': const VScene([Color(0xFFE6F6FF), Color(0xFFFFEFE0)], null, Color(0xFF2A6BD8), 'none', 'gauge'),
  'examsim': const VScene([Color(0xFFFFE6E6), Color(0xFFEAE6FF)], null, Color(0xFFE5484D), 'none', 'stopwatch'),
  'testmaker': const VScene([Color(0xFFE5FFF3), Color(0xFFE8EEFF)], Icons.print_rounded, Color(0xFF14A37F), 'bounce', 'paper'),
  'certs': const VScene([Color(0xFFFFF3D1), Color(0xFFFFE0E6)], null, Color(0xFFE0A100), 'none', 'medal'),
  'ielts1': const VScene([Color(0xFFFFEFE0), Color(0xFFE0F0FF)], Icons.question_answer_rounded, Color(0xFFFF7A45), 'bounce', 'bubbles'),
  'ielts2': const VScene([Color(0xFFE6FFF0), Color(0xFFFFF0E0)], null, Color(0xFF1FA67A), 'none', 'cuecard'),
  'ielts3': const VScene([Color(0xFFEAE8FF), Color(0xFFE0FAFF)], Icons.forum_rounded, Color(0xFF5B5BD6), 'swing', 'rings',
      orbit: [Icons.public_rounded, Icons.balance_rounded, Icons.psychology_rounded]),
  'ieltswrite': const VScene([Color(0xFFFFF1E6), Color(0xFFF2E8FF)], Icons.history_edu_rounded, Color(0xFFC2410C), 'write', 'paper', label: '250'),
  'ieltssim': const VScene([Color(0xFFFFF4D6), Color(0xFFE0EEFF)], null, Color(0xFFD97706), 'pulse', 'badge',
      label: 'IELTS', orbit: [Icons.menu_book_rounded, Icons.headphones_rounded, Icons.edit_rounded, Icons.mic_rounded]),
  'toeflsim': const VScene([Color(0xFFE3F0FF), Color(0xFFFFE6EE)], null, Color(0xFF1D4ED8), 'pulse', 'badge',
      label: 'TOEFL', orbit: [Icons.school_rounded, Icons.computer_rounded, Icons.headset_mic_rounded, Icons.timer_rounded]),
  'call': const VScene([Color(0xFFFFE0EC), Color(0xFFE0F0FF)], Icons.call_rounded, Color(0xFF22B07D), 'pulse', 'waves'),
  'life': const VScene([Color(0xFFE0F4FF), Color(0xFFFFF0DC)], Icons.flight_takeoff_rounded, Color(0xFF3D7BFF), 'float', 'bubbles'),
  'handwrite': const VScene([Color(0xFFFFF4E0), Color(0xFFF0E4FF)], Icons.draw_rounded, Color(0xFFB04BE0), 'write', 'notebook'),
  'ieltsplan': const VScene([Color(0xFFFFE8E0), Color(0xFFE3FFF2)], Icons.flag_rounded, Color(0xFFE5484D), 'bounce', 'path'),
  'learn': const VScene([Color(0xFFFFE3F1), Color(0xFFDDEBFF)], Icons.school_rounded, Color(0xFF7C5CFF), 'float', 'path'),
  'labs': const VScene([Color(0xFFE0FFF6), Color(0xFFF3E3FF)], Icons.science_rounded, Color(0xFF0FA39A), 'bounce', 'sparkles',
      orbit: [Icons.auto_awesome_rounded, Icons.translate_rounded, Icons.lightbulb_rounded]),
  'theater': const VScene([Color(0xFFF1E4FF), Color(0xFFFFE0EC)], Icons.theater_comedy_rounded, Color(0xFF6A3FD8), 'swing', 'confetti'),
  'world': const VScene([Color(0xFFD6F0FF), Color(0xFFE9FFE0)], Icons.public_rounded, Color(0xFF2E9BEA), 'spin', 'rings',
      orbit: [Icons.rocket_launch_rounded, Icons.forest_rounded, Icons.location_city_rounded]),
  'lens': const VScene([Color(0xFFE0FAFF), Color(0xFFF0E6FF)], Icons.center_focus_strong_rounded, Color(0xFF14A3B8), 'pulse', 'sparkles',
      orbit: [Icons.photo_camera_rounded, Icons.label_rounded, Icons.translate_rounded]),
  'characters': const VScene([Color(0xFFFFE3F1), Color(0xFFFFF4D6)], Icons.diversity_3_rounded, Color(0xFFFF5FA8), 'bounce', 'bubbles'),
  'careers': const VScene([Color(0xFFE3EEFF), Color(0xFFE0FFF6)], Icons.business_center_rounded, Color(0xFF3D7BFF), 'swing', 'bars'),
  'explorer': const VScene([Color(0xFFFFF0E0), Color(0xFFE6E3FF)], Icons.explore_rounded, Color(0xFFFF8A3D), 'spin', 'path'),
  'insights': const VScene([Color(0xFFF0E6FF), Color(0xFFE0F7F1)], Icons.psychology_rounded, Color(0xFF7C5CFF), 'pulse', 'gauge'),
  'funpark': const VScene([Color(0xFFFFE3F1), Color(0xFFFFF1C9)], Icons.toys_rounded, Color(0xFFFF5FA8), 'bounce', 'confetti',
      orbit: [Icons.celebration_rounded, Icons.extension_rounded, Icons.star_rounded]),
  'journey': const VScene([Color(0xFFF1E9FF), Color(0xFFFFE3F1)], Icons.route_rounded, Color(0xFF7C5CFF), 'bounce', 'path',
      orbit: [Icons.flag_rounded, Icons.school_rounded, Icons.emoji_events_rounded]),
  'dayplan': const VScene([Color(0xFFFFF1C9), Color(0xFFFFE3F1)], Icons.today_rounded, Color(0xFFFF5FA8), 'pulse', 'sparkles',
      orbit: [Icons.timer_rounded, Icons.check_circle_rounded, Icons.wb_sunny_rounded]),
  'world3d': const VScene([Color(0xFF2B2A5C), Color(0xFF7C5CFF)], Icons.view_in_ar_rounded, Color(0xFFFFC94D), 'spin', 'sparkles',
      orbit: [Icons.public_rounded, Icons.pets_rounded, Icons.rocket_launch_rounded]),
  'account': const VScene([Color(0xFFE9E3FF), Color(0xFFFFE9DC)], Icons.emoji_events_rounded, Color(0xFFFF9F1C), 'swing', 'sparkles'),
  for (var i = 0; i < _levels.length; i++)
    'lvl$i': VScene([_lvlColors[i][0], _lvlColors[i][1]], null, _lvlColors[i][2], 'pulse', 'stairs', label: _levels[i], step: i),
};

class VectorPainter extends CustomPainter {
  final VScene sc;
  final double t;
  VectorPainter(this.sc, this.t);

  @override
  void paint(Canvas c, Size size) {
    // لوحة ٤٠٠×٤٠٠ ثابتة
    final k = math.max(size.width, size.height) / 400;
    c.save();
    c.translate((size.width - 400 * k) / 2, (size.height - 400 * k) / 2);
    c.scale(k);
    _bg(c);
    _decor(c);
    _orbit(c);
    _main(c);
    c.restore();
  }

  // ------------------------------------------------ الخلفية
  void _bg(Canvas c) {
    const r = Rect.fromLTWH(0, 0, 400, 400);
    c.drawRect(r, Paint()..shader = LinearGradient(colors: sc.bg, begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(r));
    final blob = Paint()..color = Colors.white.withValues(alpha: 0.38);
    c.drawCircle(Offset(80 + 18 * _s(t, 12), 70 + 12 * _s(t, 6)), 90, blob);
    c.drawCircle(Offset(330 + 14 * _s(t, 12, 2), 330 + 16 * _s(t, 6, 1)), 110, blob);
    c.drawCircle(Offset(340, 60), 40 + 6 * _s(t, 4), Paint()..color = sc.color.withValues(alpha: 0.10));
  }

  // ------------------------------------------------ الرمز الرئيسي
  void _main(Canvas c) {
    final ic = sc.main;
    if (ic == null) return;
    var o = const Offset(200, 200);
    var a = 0.0, s = 1.0;
    switch (sc.motion) {
      case 'bounce':
        o += Offset(0, -18 * _s(t, 2).abs());
        s = 1 + 0.04 * _s(t, 1);
      case 'pulse':
        s = 1 + 0.08 * _s(t, 2);
      case 'swing':
        a = 0.18 * _s(t, 3);
      case 'float':
        o += Offset(0, 12 * _s(t, 4));
        a = 0.05 * _s(t, 6);
      case 'spin':
        a = _tau * t / 12;
      case 'write':
        o += Offset(40 * _s(t, 2), 10 * _s(t, 1));
        a = -0.3 + 0.1 * _s(t, 1);
    }
    final big = ['triad', 'notebook', 'paper', 'stairs', 'bars', 'path', 'bubbles'].contains(sc.decor);
    final size = big ? 96.0 : 150.0;
    if (sc.decor == 'notebook' || sc.decor == 'paper') o = o.translate(70, 40);
    if (sc.decor == 'bars') o = const Offset(290, 110) + (o - const Offset(200, 200));
    if (sc.decor == 'stairs') o = const Offset(110, 120) + (o - const Offset(200, 200));
    if (sc.decor == 'path') o = const Offset(200, 150) + (o - const Offset(200, 200));
    if (sc.decor == 'bubbles') o = const Offset(200, 230) + (o - const Offset(200, 200));
    // ظل ناعم
    c.drawOval(Rect.fromCenter(center: Offset(o.dx, o.dy + size * 0.55), width: size * 0.7, height: 16), Paint()..color = Colors.black.withValues(alpha: 0.06));
    // دائرة بيضاء خلف الرمز
    c.drawCircle(o, size * 0.62 * s, Paint()..color = Colors.white.withValues(alpha: 0.9));
    c.drawCircle(o, size * 0.62 * s, Paint()
      ..color = sc.color.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);
    _icon(c, ic, o, size * 0.72 * s, sc.color, a);
  }

  void _icon(Canvas c, IconData ic, Offset o, double size, Color col, [double angle = 0]) {
    final tp = TextPainter(
      text: TextSpan(text: String.fromCharCode(ic.codePoint), style: TextStyle(fontFamily: ic.fontFamily, package: ic.fontPackage, fontSize: size, color: col)),
      textDirection: TextDirection.ltr,
    )..layout();
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(angle);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
  }

  void _text(Canvas c, String s, Offset o, double size, Color col, {FontWeight w = FontWeight.w900}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: size, color: col, fontWeight: w, letterSpacing: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, Offset(o.dx - tp.width / 2, o.dy - tp.height / 2));
  }

  // ------------------------------------------------ رموز صغيرة تدور حول المركز
  void _orbit(Canvas c) {
    final n = sc.orbit.length;
    for (var i = 0; i < n; i++) {
      final ang = _tau * (t / 12 + i / n);
      final o = Offset(200 + 140 * math.cos(ang), 200 + 120 * math.sin(ang));
      c.drawCircle(o, 26, Paint()..color = Colors.white.withValues(alpha: 0.92));
      _icon(c, sc.orbit[i], o, 30, sc.color.withValues(alpha: 0.85));
    }
  }

  // ------------------------------------------------ الزخارف الخاصة
  void _decor(Canvas c) {
    final col = sc.color;
    switch (sc.decor) {
      case 'waves':
        for (var j = 0; j < 3; j++) {
          final p = Path();
          for (var x = 0.0; x <= 400; x += 6) {
            final y = 300 + j * 26 + (22 - j * 5) * math.sin(x / 38 + t * 3 + j);
            if (x == 0) {
              p.moveTo(x, y);
            } else {
              p.lineTo(x, y);
            }
          }
          c.drawPath(p, Paint()
            ..color = col.withValues(alpha: 0.35 - j * 0.08)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round);
        }
      case 'triad':
        const icons = [Icons.headphones_rounded, Icons.mic_rounded, Icons.edit_rounded];
        const cols = [Color(0xFF4A90E2), Color(0xFFFF5FA8), Color(0xFFFF9F1C)];
        final pts = [for (var i = 0; i < 3; i++) Offset(200 + 115 * math.cos(_tau * (t / 12 + i / 3) - math.pi / 2), 200 + 115 * math.sin(_tau * (t / 12 + i / 3) - math.pi / 2))];
        final line = Paint()
          ..color = col.withValues(alpha: 0.5)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < 3; i++) {
          c.drawLine(pts[i], pts[(i + 1) % 3], line);
          // نبضة تسير على الخط
          final f = ((t * 0.5 + i / 3) % 1);
          c.drawCircle(Offset.lerp(pts[i], pts[(i + 1) % 3], f)!, 7, Paint()..color = Colors.white);
        }
        for (var i = 0; i < 3; i++) {
          c.drawCircle(pts[i], 44 + 3 * _s(t, 2, i * 2.0), Paint()..color = Colors.white);
          c.drawCircle(pts[i], 44 + 3 * _s(t, 2, i * 2.0), Paint()
            ..color = cols[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
          _icon(c, icons[i], pts[i], 46, cols[i]);
        }
      case 'bars':
        const h0 = [70.0, 110, 95, 150, 190];
        for (var i = 0; i < 5; i++) {
          final grow = (0.55 + 0.45 * (0.5 + 0.5 * _s(t, 4, i * 0.7)));
          final h = h0[i] * grow;
          final r = RRect.fromRectAndRadius(Rect.fromLTWH(50 + i * 62.0, 340 - h, 44, h), const Radius.circular(12));
          c.drawRRect(r, Paint()..color = Color.lerp(const Color(0xFF9FB4FF), col, i / 4)!);
        }
        final line = Path()..moveTo(72, 260);
        for (var i = 1; i < 5; i++) {
          line.lineTo(72 + i * 62.0, 330 - h0[i] * (0.55 + 0.45 * (0.5 + 0.5 * _s(t, 4, i * 0.7))) - 22);
        }
        c.drawPath(line, Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
      case 'notebook':
        final page = RRect.fromRectAndRadius(const Rect.fromLTWH(70, 60, 220, 290), const Radius.circular(18));
        c.drawRRect(page.shift(const Offset(6, 8)), Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawRRect(page, Paint()..color = Colors.white);
        for (var i = 0; i < 7; i++) {
          c.drawCircle(Offset(70, 90 + i * 38.0), 7, Paint()..color = col.withValues(alpha: 0.7));
        }
        final written = (t % 6) / 6; // سطور تُكتب ثم تُمحى
        for (var i = 0; i < 6; i++) {
          final f = ((written * 6) - i).clamp(0.0, 1.0);
          if (f <= 0) continue;
          c.drawLine(Offset(100, 100 + i * 38.0), Offset(100 + 160 * f, 100 + i * 38.0), Paint()
            ..color = (i == 0 ? col : const Color(0xFF8C8FA8)).withValues(alpha: 0.75)
            ..strokeWidth = i == 0 ? 8 : 5
            ..strokeCap = StrokeCap.round);
        }
      case 'paper':
        final page = RRect.fromRectAndRadius(const Rect.fromLTWH(60, 50, 230, 300), const Radius.circular(16));
        c.drawRRect(page.shift(const Offset(6, 8)), Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawRRect(page, Paint()..color = Colors.white);
        final shown = ((t % 4) / 4 * 6).floor();
        for (var i = 0; i < 5; i++) {
          final y = 95 + i * 50.0;
          c.drawLine(Offset(110, y), Offset(260, y), Paint()
            ..color = const Color(0xFFB8BCD0)
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round);
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(88, y), width: 24, height: 24), const Radius.circular(6)),
              Paint()..color = col.withValues(alpha: 0.18));
          if (i < shown) _icon(c, Icons.check_rounded, Offset(88, y), 26, col);
        }
        if (sc.label.isNotEmpty) _text(c, sc.label, const Offset(175, 330), 22, col);
      case 'stairs':
        final active = sc.step >= 0 ? sc.step : ((t / 1.5).floor() % 7);
        for (var i = 0; i < 7; i++) {
          final x = 40 + i * 48.0, h = 40 + i * 34.0;
          final on = i == active;
          final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, 360 - h, 44, h), const Radius.circular(10));
          c.drawRRect(r, Paint()..color = on ? col : col.withValues(alpha: 0.18 + i * 0.05));
          if (sc.step < 0) _text(c, _levels[i].replaceAll('Pre-', 'P'), Offset(x + 22, 345), 13, on ? Colors.white : col);
        }
        if (sc.step >= 0) {
          // نجمة تقفز فوق درجة المستوى
          final x = 40 + sc.step * 48.0 + 22, top = 360 - (40 + sc.step * 34.0);
          _icon(c, Icons.star_rounded, Offset(x, top - 24 - 14 * _s(t, 2).abs()), 34, const Color(0xFFFFB300));
          final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(200, 110), width: 210, height: 96), const Radius.circular(48));
          c.drawRRect(pill.shift(const Offset(0, 6)), Paint()..color = Colors.black.withValues(alpha: 0.06));
          c.drawRRect(pill, Paint()..color = Colors.white);
          _text(c, sc.label, const Offset(200, 110), sc.label.length > 3 ? 40 : 52, col);
        }
      case 'calendar':
        final card = RRect.fromRectAndRadius(const Rect.fromLTWH(60, 60, 280, 290), const Radius.circular(26));
        c.drawRRect(card.shift(const Offset(6, 8)), Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawRRect(card, Paint()..color = Colors.white);
        c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(60, 60, 280, 64), topLeft: const Radius.circular(26), topRight: const Radius.circular(26)), Paint()..color = col);
        for (final x in [120.0, 280.0]) {
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 58), width: 16, height: 40), const Radius.circular(8)), Paint()..color = const Color(0xFF4B4E6D));
        }
        final day = (t / 1.2).floor() % 20;
        for (var i = 0; i < 20; i++) {
          final cx = 92 + (i % 5) * 54.0, cy = 160 + (i ~/ 5) * 50.0;
          if (i < day) {
            _icon(c, Icons.check_circle_rounded, Offset(cx, cy), 30, const Color(0xFF2EC4A0));
          } else if (i == day) {
            c.drawCircle(Offset(cx, cy), 18 + 3 * _s(t, 1.2), Paint()..color = col.withValues(alpha: 0.85));
            _text(c, '${i + 1}', Offset(cx, cy), 15, Colors.white);
          } else {
            _text(c, '${i + 1}', Offset(cx, cy), 15, const Color(0xFF9DA0B8), w: FontWeight.w700);
          }
        }
      case 'bubbles':
        for (var i = 0; i < 5; i++) {
          final p = ((t / 6) + i / 5) % 1;
          final x = 70 + (i * 71) % 260 + 10 * _s(t, 3, i.toDouble());
          final y = 390 - p * 360;
          final w = 70.0 + (i % 3) * 22;
          final alpha = p < 0.1 ? p / 0.1 : (p > 0.85 ? (1 - p) / 0.15 : 1.0);
          final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: w, height: 40), const Radius.circular(20));
          c.drawRRect(r, Paint()..color = (i.isEven ? Colors.white : col).withValues(alpha: 0.9 * alpha));
          for (var d = 0; d < 3; d++) {
            c.drawCircle(Offset(x - 14 + d * 14.0, y), 4, Paint()..color = (i.isEven ? col : Colors.white).withValues(alpha: alpha));
          }
        }
      case 'rings':
        for (var i = 0; i < 3; i++) {
          final p = ((t / 2) + i / 3) % 1;
          c.drawCircle(const Offset(200, 200), 90 + p * 110, Paint()
            ..color = col.withValues(alpha: 0.35 * (1 - p))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6);
        }
      case 'confetti':
        final rnd = math.Random(5);
        const cs = [Color(0xFFFF5FA8), Color(0xFF4A90E2), Color(0xFFFFB300), Color(0xFF2EC4A0), Color(0xFF9B6BFF)];
        for (var i = 0; i < 40; i++) {
          final x0 = rnd.nextDouble() * 400, speed = 0.5 + rnd.nextDouble(), ph = rnd.nextDouble();
          final p = ((t / 6) * speed + ph) % 1;
          final x = x0 + 18 * math.sin(p * 9 + i);
          final y = -20 + p * 440;
          c.save();
          c.translate(x, y);
          c.rotate(p * 12 + i);
          c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -3, 12, 6), const Radius.circular(2)), Paint()..color = cs[i % cs.length]);
          c.restore();
        }
      case 'gauge':
        const ctr = Offset(200, 260);
        const segs = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
        const segCol = [Color(0xFF2EC4A0), Color(0xFF7BD389), Color(0xFF4A90E2), Color(0xFF6C63FF), Color(0xFFFF9F1C), Color(0xFFFF5FA8)];
        for (var i = 0; i < 6; i++) {
          c.drawArc(Rect.fromCircle(center: ctr, radius: 140), math.pi + i * math.pi / 6 + 0.03, math.pi / 6 - 0.06, false, Paint()
            ..color = segCol[i]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 34);
          final a = math.pi + (i + 0.5) * math.pi / 6;
          _text(c, segs[i], ctr + Offset(100 * math.cos(a), 100 * math.sin(a)), 16, segCol[i]);
        }
        // المؤشر يتحرك صعودًا عبر المستويات
        final p = 0.5 + 0.5 * _s(t, 6, -math.pi / 2);
        final ang = math.pi + 0.15 + p * (math.pi - 0.3);
        final tip = ctr + Offset(120 * math.cos(ang), 120 * math.sin(ang));
        c.drawLine(ctr, tip, Paint()
          ..color = const Color(0xFF2B2D42)
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round);
        c.drawCircle(ctr, 18, Paint()..color = const Color(0xFF2B2D42));
        c.drawCircle(ctr, 8, Paint()..color = Colors.white);
        _icon(c, Icons.flag_rounded, const Offset(200, 330), 40, col);
      case 'stopwatch':
        const ctr = Offset(200, 215);
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(200, 72), width: 50, height: 26), const Radius.circular(8)), Paint()..color = const Color(0xFF4B4E6D));
        c.drawCircle(ctr + const Offset(0, 6), 132, Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawCircle(ctr, 130, Paint()..color = Colors.white);
        c.drawCircle(ctr, 130, Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12);
        final frac = (t % 12) / 12;
        c.drawArc(Rect.fromCircle(center: ctr, radius: 100), -math.pi / 2, _tau * frac, true, Paint()..color = col.withValues(alpha: 0.16));
        for (var i = 0; i < 12; i++) {
          final a = _tau * i / 12;
          c.drawLine(ctr + Offset(112 * math.cos(a), 112 * math.sin(a)), ctr + Offset(100 * math.cos(a), 100 * math.sin(a)), Paint()
            ..color = const Color(0xFF9DA0B8)
            ..strokeWidth = 4);
        }
        final a = -math.pi / 2 + _tau * frac;
        c.drawLine(ctr, ctr + Offset(95 * math.cos(a), 95 * math.sin(a)), Paint()
          ..color = col
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round);
        c.drawCircle(ctr, 12, Paint()..color = col);
      case 'medal':
        final a = 0.12 * _s(t, 3);
        c.save();
        c.translate(200, 40);
        c.rotate(a);
        c.drawPath(Path()..addPolygon(const [Offset(-60, 0), Offset(-20, 0), Offset(10, 150), Offset(-30, 150)], true), Paint()..color = const Color(0xFF4A90E2));
        c.drawPath(Path()..addPolygon(const [Offset(60, 0), Offset(20, 0), Offset(-10, 150), Offset(30, 150)], true), Paint()..color = const Color(0xFFFF5FA8));
        c.drawCircle(const Offset(0, 220), 82, Paint()..color = const Color(0xFFE0A100));
        c.drawCircle(const Offset(0, 220), 64, Paint()..color = const Color(0xFFFFD44D));
        c.restore();
        _icon(c, Icons.star_rounded, Offset(200 - 220 * math.sin(a), 40 + 220 * math.cos(a)), 70, Colors.white);
        for (var i = 0; i < 6; i++) {
          final p = ((t / 3) + i / 6) % 1;
          final ang = _tau * i / 6 + t * 0.4;
          final o = const Offset(200, 260) + Offset(140 * math.cos(ang), 120 * math.sin(ang));
          _icon(c, Icons.auto_awesome, o, 18 + 10 * math.sin(p * math.pi), const Color(0xFFFFB300).withValues(alpha: math.sin(p * math.pi)));
        }
      case 'cuecard':
        final card = RRect.fromRectAndRadius(const Rect.fromLTWH(50, 90, 230, 250), const Radius.circular(20));
        c.save();
        c.translate(165, 215);
        c.rotate(-0.06 + 0.03 * _s(t, 4));
        c.translate(-165, -215);
        c.drawRRect(card.shift(const Offset(6, 8)), Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawRRect(card, Paint()..color = Colors.white);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(70, 112, 150, 18), const Radius.circular(9)), Paint()..color = col);
        for (var i = 0; i < 4; i++) {
          c.drawCircle(Offset(80, 165 + i * 40.0), 6, Paint()..color = col.withValues(alpha: 0.6));
          c.drawLine(Offset(98, 165 + i * 40.0), Offset(250 - (i % 2) * 40, 165 + i * 40.0), Paint()
            ..color = const Color(0xFFB8BCD0)
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round);
        }
        c.restore();
        // مؤقّت الدقيقتين
        const ctr = Offset(305, 285);
        final frac = (t % 12) / 12;
        c.drawCircle(ctr, 62, Paint()..color = Colors.white);
        c.drawArc(Rect.fromCircle(center: ctr, radius: 50), -math.pi / 2, _tau * (1 - frac), false, Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round);
        _text(c, '2:00', ctr, 20, col);
      case 'path':
        final p = Path()
          ..moveTo(30, 360)
          ..cubicTo(140, 380, 90, 260, 200, 270)
          ..cubicTo(320, 280, 260, 170, 370, 170);
        c.drawPath(p, Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round);
        c.drawPath(p, Paint()
          ..color = col.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
        final m = p.computeMetrics().first;
        final pos = m.getTangentForOffset(m.length * ((t / 4) % 1))!.position;
        c.drawCircle(pos, 14, Paint()..color = col);
        c.drawCircle(pos, 6, Paint()..color = Colors.white);
        _icon(c, Icons.flag_rounded, const Offset(372, 145), 40, const Color(0xFFFF5FA8));
      case 'sparkles':
        for (var i = 0; i < 9; i++) {
          final p = ((t / 2) + i / 9) % 1;
          final ang = _tau * i / 9;
          final o = const Offset(200, 200) + Offset(150 * math.cos(ang), 140 * math.sin(ang));
          _icon(c, Icons.auto_awesome, o, 18 + 18 * math.sin(p * math.pi), col.withValues(alpha: math.sin(p * math.pi)));
        }
        c.drawCircle(const Offset(200, 200), 120 + 6 * _s(t, 2), Paint()..color = col.withValues(alpha: 0.12));
      case 'badge':
        final s = 1 + 0.05 * _s(t, 2);
        final pill = RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(200, 200), width: 230 * s, height: 110 * s), Radius.circular(55 * s));
        c.drawRRect(pill.shift(const Offset(0, 8)), Paint()..color = Colors.black.withValues(alpha: 0.07));
        c.drawRRect(pill, Paint()..color = col);
        _text(c, sc.label, const Offset(200, 200), 52 * s, Colors.white);
    }
  }

  @override
  bool shouldRepaint(VectorPainter o) => o.t != t || o.sc != sc;
}
