import 'package:flutter/material.dart';

import 'theme.dart';

// =====================================================================
// 🏷️ اسم التطبيق. غيّر الاسم من هنا فقط، وسيتغير في كل مكان.
// =====================================================================
class Brand {
  static const nameAr = 'مدى';
  static const nameEn = 'Mada';
  static const tagline = 'أتقن الإنجليزية، وانطلق إلى العالم';
}

/// كلمة «مدى» بخط الرقعة الذهبي، مع لمعة تتحرك عليها وهالة خلفها.
class Wordmark extends StatefulWidget {
  final double size;
  const Wordmark({super.key, this.size = 104});
  @override
  State<Wordmark> createState() => _WordmarkState();
}

class _WordmarkState extends State<Wordmark> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          final t = c.value;
          final glow = 0.35 + 0.35 * (0.5 - (t - 0.5).abs()) * 2;
          return Stack(alignment: Alignment.center, children: [
            Text(Brand.nameAr,
                style: ruqaa(widget.size, color: Colors.transparent).copyWith(shadows: [
                  Shadow(color: MC.gold.withValues(alpha: glow), blurRadius: 28),
                  Shadow(color: MC.goldLight.withValues(alpha: glow * 0.6), blurRadius: 8),
                ])),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (r) => LinearGradient(
                begin: Alignment(-3 + 4 * t, 0),
                end: Alignment(-1 + 4 * t, 0),
                colors: const [MC.goldDeep, MC.goldPale, Colors.white, MC.goldPale, MC.goldDeep],
                stops: const [0, 0.4, 0.5, 0.6, 1],
                tileMode: TileMode.mirror,
              ).createShader(r),
              child: Text(Brand.nameAr, style: ruqaa(widget.size, color: Colors.white)),
            ),
          ]);
        },
      );
}

/// شارة صغيرة للتطبيق (للشريط العلوي)
class BrandMark extends StatelessWidget {
  final double size;
  final bool onDark;
  const BrandMark({super.key, this.size = 40, this.onDark = false});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(gradient: onDark ? MG.gold : MG.ocean, shape: BoxShape.circle),
        child: Text(Brand.nameAr,
            style: ruqaa(size * 0.42, color: onDark ? MC.night : Colors.white).copyWith(height: 1.1)),
      );
}
