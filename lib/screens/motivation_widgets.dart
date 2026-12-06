import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../motivation.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

// =====================================================================
// 🌳 بطاقة الشجرة + 🏅 تحدي الشهر + رفّ الشارات
// =====================================================================

class GrowthTreeCard extends StatefulWidget {
  const GrowthTreeCard({super.key});
  @override
  State<GrowthTreeCard> createState() => _GrowthTreeCardState();
}

class _GrowthTreeCardState extends State<GrowthTreeCard> with SingleTickerProviderStateMixin {
  late final AnimationController sway = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final t = treeOf(s);
    final anim = s.settings.animArt;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: t.wilting ? const [Color(0xFFF6EBDD), Color(0xFFEDE7F0)] : const [Color(0xFFE2F7EA), Color(0xFFE8F3FF)]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: MS.soft,
      ),
      child: Row(children: [
        SizedBox(
          width: 110,
          height: 110,
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: sway,
              builder: (_, __) => CustomPaint(painter: _TreePainter(t.stage, t.wilting, anim ? sway.value : 0)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Tx('شجرتك: ${t.name}', style: display(18)),
            Tx(
              t.wilting
                  ? 'شجرتك عطشى 🥀 تعلّم اليوم ولو ٥ دقائق لتعود خضراء.'
                  : t.stage == 6
                      ? 'شجرتك مثمرة! 🍎 حافظ عليها بالتعلّم كل يوم.'
                      : 'تعلّمت ${t.days} يومًا. باقي ${t.toNext} حتى «${TreeState.names[t.stage + 1]}».',
              style: const TextStyle(height: 1.5, fontSize: 13.5),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: t.stage == 6
                    ? 1
                    : (t.days - TreeState.thresholds[t.stage]) / (TreeState.thresholds[t.stage + 1] - TreeState.thresholds[t.stage]),
                minHeight: 8,
                backgroundColor: Colors.white,
                color: t.wilting ? const Color(0xFFC08A4A) : MC.teal,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _TreePainter extends CustomPainter {
  final int stage;
  final bool wilting;
  final double t;
  _TreePainter(this.stage, this.wilting, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final ground = h * 0.88;
    // التربة
    canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, ground), width: w * 0.8, height: h * 0.14), Paint()..color = const Color(0xFFB98A5E));
    final leaf = wilting ? const Color(0xFFC9A66B) : const Color(0xFF34B26A);
    final leafDark = wilting ? const Color(0xFFA9824A) : const Color(0xFF239055);
    final bark = const Color(0xFF8A5A3B);
    final swing = math.sin(t * math.pi * 2) * (wilting ? 0.5 : 1.0);
    if (stage == 0) {
      canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, ground - 4), width: 16, height: 11), Paint()..color = const Color(0xFF7A4E2D));
      return;
    }
    final heights = [0, 0.18, 0.32, 0.48, 0.62, 0.7, 0.74];
    final trunkH = h * heights[stage];
    final top = Offset(w / 2 + swing * 2, ground - trunkH);
    final trunk = Paint()
      ..color = stage <= 2 ? leafDark : bark
      ..strokeWidth = stage <= 2 ? 3 : 4.0 + stage * 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w / 2, ground - 2), top, trunk);
    if (stage <= 2) {
      // أوراق البرعم
      final droop = wilting ? 0.6 : 0.0;
      for (final dir in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(top.dx, top.dy + 4)
          ..quadraticBezierTo(top.dx + dir * 14, top.dy - 10 + droop * 18, top.dx + dir * (stage == 1 ? 12 : 20), top.dy + 2 + droop * 14)
          ..quadraticBezierTo(top.dx + dir * 6, top.dy + 6, top.dx, top.dy + 4);
        canvas.drawPath(path, Paint()..color = leaf);
      }
      return;
    }
    // فروع
    if (stage >= 4) {
      for (final (dx, dy) in const [(-0.18, 0.55), (0.2, 0.62)]) {
        canvas.drawLine(Offset(w / 2, ground - trunkH * dy), Offset(w / 2 + w * dx + swing * 2, ground - trunkH * (dy + 0.25)),
            Paint()
              ..color = bark
              ..strokeWidth = 3
              ..strokeCap = StrokeCap.round);
      }
    }
    // التاج
    final r = w * (0.12 + stage * 0.035);
    final blobs = [
      Offset(top.dx, top.dy),
      Offset(top.dx - r * 0.75, top.dy + r * 0.35),
      Offset(top.dx + r * 0.75, top.dy + r * 0.35),
      if (stage >= 4) Offset(top.dx, top.dy - r * 0.5),
    ];
    for (final b in blobs) {
      canvas.drawCircle(b + Offset(swing * 1.5, wilting ? 3 : 0), r * 0.75, Paint()..color = leafDark);
    }
    for (final b in blobs) {
      canvas.drawCircle(b + Offset(swing * 2, wilting ? 2 : -2), r * 0.62, Paint()..color = leaf);
    }
    // زهور وثمار
    if (stage >= 5 && !wilting) {
      final rnd = math.Random(7);
      for (var i = 0; i < 7; i++) {
        final a = rnd.nextDouble() * math.pi * 2, d = rnd.nextDouble() * r * 0.9;
        final c = top + Offset(math.cos(a) * d + swing * 2, math.sin(a) * d * 0.8);
        canvas.drawCircle(c, stage == 6 ? 4.2 : 3, Paint()..color = stage == 6 ? const Color(0xFFE5484D) : const Color(0xFFFF9BC9));
      }
    }
  }

  @override
  bool shouldRepaint(_TreePainter o) => o.t != t || o.stage != stage || o.wilting != wilting;
}

// ------------------------------------------------------------------ الشارات
class Badges {
  static const _k = 'mada_badges';
  static Future<List<String>> load() async => (await SharedPreferences.getInstance()).getStringList(_k) ?? [];
  static Future<bool> award(String key) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList(_k) ?? [];
    if (l.contains(key)) return false;
    l.add(key);
    await p.setStringList(_k, l);
    return true;
  }

  static const _meta = {
    'vocab': ('📚', 'المفردات'),
    'listen': ('🎧', 'الاستماع'),
    'speak': ('🗣️', 'المحادثة'),
    'streak': ('🔥', 'الثبات'),
  };
  static (String, String) meta(String key) {
    final id = key.split(':').last;
    return _meta[id] ?? ('🏅', id);
  }
}

class MonthChallengeCard extends StatefulWidget {
  const MonthChallengeCard({super.key});
  @override
  State<MonthChallengeCard> createState() => _MonthChallengeCardState();
}

class _MonthChallengeCardState extends State<MonthChallengeCard> {
  bool _celebrated = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final now = DateTime.now();
    final c = monthChallenge(s, now);
    final daysLeft = DateTime(now.year, now.month + 1, 1).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (c.done && !_celebrated) {
      _celebrated = true;
      Badges.award(c.badgeKey(now)).then((isNew) {
        if (isNew && context.mounted) snack(context, '🏅 حصلت على شارة «${c.title}»!');
      });
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFF0C9), Color(0xFFFFE0EE)]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: MS.soft,
      ),
      child: Row(children: [
        Text(c.emoji, style: const TextStyle(fontSize: 40)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Tx('تحدي الشهر: ${c.title}', style: display(17))),
              if (c.done) const Text('🏅', style: TextStyle(fontSize: 22)),
            ]),
            Tx(c.done ? 'أنجزت التحدي! الشارة في رفّك.' : '${c.desc} · باقي $daysLeft يومًا', style: const TextStyle(fontSize: 13, height: 1.5)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: c.ratio, minHeight: 8, backgroundColor: Colors.white, color: MC.goldDeep),
                ),
              ),
              const SizedBox(width: 8),
              Text('${c.progress}/${c.goal}', style: enText(13, weight: FontWeight.w800)),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class BadgeShelf extends StatelessWidget {
  const BadgeShelf({super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<String>>(
        future: Badges.load(),
        builder: (context, snap) {
          final list = snap.data ?? const [];
          return Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Tx('رفّ الشارات', style: display(17)),
              const SizedBox(height: 8),
              if (list.isEmpty)
                const Tx('أنجز تحدي الشهر لتحصل على أول شارة.', style: TextStyle(color: MC.muted))
              else
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final k in list.reversed)
                    Container(
                      width: 92,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: MC.goldPale, borderRadius: BorderRadius.circular(18)),
                      child: Column(children: [
                        Text(Badges.meta(k).$1, style: const TextStyle(fontSize: 30)),
                        Tx(Badges.meta(k).$2, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                        Text(k.split(':').first, style: enText(11, color: MC.muted)),
                      ]),
                    ),
                ]),
            ]),
          );
        },
      );
}

